package dev.charanbalaji.mywalls

import android.app.WallpaperManager
import android.content.*
import android.graphics.*
import android.os.*
import androidx.core.content.FileProvider
import androidx.work.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

private const val job = "mywalls.gallery.refresh"
internal fun install(context: Context, file: File, which: Int) {
    require(which in 1..3)
    val service = WallpaperManager.getInstance(context)
    file.inputStream().use { service.setStream(it, null, false, which) }
}

class GalleryCycle(context:Context, params:WorkerParameters):Worker(context,params) {
    override fun doWork(): Result {
        val folder = File(applicationContext.filesDir,"cycle")
        val images = folder.listFiles()?.filter { it.extension=="jpg" }?.sortedBy { it.name } ?: return Result.failure()
        if(images.isEmpty()) return Result.failure()
        return try {
            val prefs = applicationContext.getSharedPreferences(job,0)
            val now=java.time.LocalDate.now()
            val day=java.time.temporal.ChronoUnit.DAYS.between(java.time.LocalDate.of(2025,3,20),now).toInt()
            val index = when(inputData.getString("mode")){
                "Daily pick" -> (day+day/images.size*3)%images.size
                "Morning, evening and night" -> (when(java.time.LocalTime.now().hour){in 6..16->0;in 17..20->1;else->2})%images.size
                else -> prefs.getInt("index",0) % images.size
            }
            install(applicationContext,images[index],inputData.getInt("where",1))
            prefs.edit().putInt("index",index+1).apply()
            Result.success()
        } catch(e:Exception) { if(runAttemptCount<3) Result.retry() else Result.failure() }
    }
}

class MainActivity : FlutterActivity() {
    private val background = Executors.newSingleThreadExecutor()
    private var pendingSave: Pair<File,MethodChannel.Result>?=null
    private var picker: MethodChannel.Result? = null
    override fun configureFlutterEngine(engine:FlutterEngine){
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger,"mywalls/device").setMethodCallHandler { call, reply ->
            if(call.method=="choose"){
                if(picker!=null) { reply.error("busy","Picker is open",null); return@setMethodCallHandler }
                picker=reply
                try { startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    type="image/*"; addCategory(Intent.CATEGORY_OPENABLE)
                },81) } catch(e:Exception){ picker=null; reply.error("photo",e.message,null) }
                return@setMethodCallHandler
            }
            background.execute {
                try {
                    val where=call.argument<Int>("where") ?: 1
                    when(call.method){
                        "accent" -> reply.success(if(Build.VERSION.SDK_INT>=31)getColor(android.R.color.system_accent1_300) else 0xfff4bb4f.toInt())
                        "save","share","live" -> {
                            val source=File(call.argument<String>("path")!!)
                            val name="Gallerie-${System.currentTimeMillis()}.png"
                            if(call.method=="save" && Build.VERSION.SDK_INT>=29){
                                val values=ContentValues().apply{
                                    put("_display_name",name);put("mime_type","image/png")
                                    put("relative_path","Pictures/Gallerie");put("is_pending",1)
                                }
                                val uri=contentResolver.insert(android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI,values)!!
                                try{
                                    contentResolver.openOutputStream(uri)!!.use{out->source.inputStream().use{it.copyTo(out)}}
                                    values.clear();values.put("is_pending",0);contentResolver.update(uri,values,null,null)
                                    reply.success(true)
                                }catch(e:Exception){contentResolver.delete(uri,null,null);throw e}
                            }else{
                                val intent=when(call.method){
                                    "save" -> Intent(Intent.ACTION_CREATE_DOCUMENT).setType("image/png").putExtra(Intent.EXTRA_TITLE,name)
                                    "live" -> {
                                        source.copyTo(File(filesDir,"motion.png"),true)
                                        Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).putExtra(WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,ComponentName(this,Motion::class.java))
                                    }
                                    else -> {
                                        val f=source.copyTo(File(File(cacheDir,"wallpapers").apply{mkdirs()},name))
                                        val uri=FileProvider.getUriForFile(this,"$packageName.wallpaper",f)
                                        Intent.createChooser(Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM,uri)
                                            .putExtra(Intent.EXTRA_TEXT,call.argument<String>("credit")).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),"Share image")
                                    }
                                }
                                runOnUiThread{
                                    try{
                                        if(call.method=="save"){pendingSave=source to reply;startActivityForResult(intent,82)}
                                        else{startActivity(intent);reply.success(true)}
                                    }catch(e:Exception){reply.error("export",e.message,null)}
                                }
                            }
                        }
                        "cycle" -> {
                            val hours=call.argument<Int>("hours")!!
                            val manager=WorkManager.getInstance(applicationContext)
                            if(hours==0) manager.cancelUniqueWork(job).result.get()
                            else {
                                val paths=call.argument<List<String>>("files")!!
                                require(paths.isNotEmpty())
                                val dir=File(filesDir,"cycle").apply { mkdirs() }
                                manager.cancelUniqueWork(job).result.get()
                                dir.listFiles()?.forEach { it.delete() }
                                paths.forEachIndexed { i,p -> File(p).copyTo(File(dir,"%05d.jpg".format(i)),true) }
                                val task=PeriodicWorkRequestBuilder<GalleryCycle>(hours.toLong(),TimeUnit.HOURS)
                                    .setInputData(workDataOf("where" to where,"mode" to call.argument<String>("source"))).build()
                                manager.enqueueUniquePeriodicWork(job,ExistingPeriodicWorkPolicy.UPDATE,task).result.get()
                            }
                            reply.success(true)
                        }
                        "apply" -> {
                            val path=File(call.argument<String>("path")!!)
                            try { install(this,path,where); reply.success(true) }
                            catch(e:Exception) {
                                val dir=File(cacheDir,"wallpapers").apply { mkdirs() }
                                val export=path.copyTo(File(dir,"scene.png"),true)
                                val uri=FileProvider.getUriForFile(this,"$packageName.wallpaper",export)
                                runOnUiThread {
                                    try {
                                        startActivity(WallpaperManager.getInstance(this).getCropAndSetWallpaperIntent(uri)
                                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                                        reply.success(false)
                                    } catch(other:Exception){ reply.error("system",other.message,null) }
                                }
                            }
                        }
                        else -> reply.notImplemented()
                    }
                }catch(e:Exception){ reply.error("device",e.message,null) }
            }
        }
    }
    @Deprecated("Platform picker callback")
    override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?){
        super.onActivityResult(requestCode,resultCode,data)
        if(requestCode==82){
            val (file,reply)=pendingSave?:return
            pendingSave=null
            val output=data?.data
            if(resultCode!=RESULT_OK||output==null){reply.success(false);return}
            background.execute{try{contentResolver.openOutputStream(output)!!.use{out->file.inputStream().use{it.copyTo(out)}};reply.success(true)}catch(e:Exception){reply.error("save",e.message,null)}}
            return
        }
        if(requestCode!=81) return
        val response=picker ?: return
        picker=null
        val uri=data?.data
        if(resultCode!=RESULT_OK || uri==null){ response.success(null); return }
        background.execute {
            try {
                val target=File.createTempFile("personal",".img",cacheDir)
                contentResolver.openInputStream(uri)!!.use { src -> target.outputStream().use { dst -> src.copyTo(dst) } }
                response.success(target.path)
            }catch(e:Exception){response.error("read",e.message,null)}
        }
    }
}
