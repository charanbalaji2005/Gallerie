package dev.charanbalaji.mywalls
import android.app.PendingIntent
import android.appwidget.*
import android.content.*
import android.graphics.*
import android.os.*
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import android.widget.*
import java.io.File
import kotlin.math.*

class Motion: WallpaperService(){
 override fun onCreateEngine()=Scene()
 inner class Scene:Engine(),Runnable{
  val timer=Handler(Looper.getMainLooper())
  var art:Bitmap?=null
  var stamp=0L
  var show=false
  var x=.5f
  val paint=Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
  override fun onOffsetsChanged(xOffset:Float,yOffset:Float,xStep:Float,yStep:Float,xPixels:Int,yPixels:Int){x=xOffset}
  override fun onVisibilityChanged(visible:Boolean){show=visible;timer.removeCallbacks(this);if(show)run()}
  override fun onSurfaceDestroyed(holder:SurfaceHolder){show=false;timer.removeCallbacks(this);super.onSurfaceDestroyed(holder)}
  override fun onDestroy(){show=false;timer.removeCallbacks(this);art?.recycle();super.onDestroy()}
  override fun run(){
   if(!show)return
   val file=File(filesDir,"motion.png")
   if(file.lastModified()!=stamp){
    stamp=file.lastModified();art?.recycle();art=BitmapFactory.decodeFile(file.path)
   }
   val c=surfaceHolder.lockCanvas()?:return
   try{
    val w=c.width.toFloat();val h=c.height.toFloat()
    val t=SystemClock.elapsedRealtime()/1000f
    c.drawColor(0xff101423.toInt())
    art?.let{
     val scale=max(w/it.width,h/it.height)*1.10f
     val dx=(w-scale*it.width)*(.3f+.4f*x+.2f*sin(t*.14f))
     val dy=(h-scale*it.height)*(.5f+.3f*cos(t*.11f))
     paint.shader=null;paint.alpha=255
     c.drawBitmap(it,null,RectF(dx,dy,dx+it.width*scale,dy+it.height*scale),paint)
    }
    paint.color=Color.WHITE
    for(i in 1..85){
     paint.alpha=(85+80*sin(i*3f+t*1.4f)).toInt()
     c.drawCircle(w*((i*.618f)%1),h*((i*i*.113f)%1),w*.0018f,paint)
    }
    paint.alpha=120
    for(i in 0..6){
     val cx=w*((t*.016f+i*.31f)%1.8f-.4f)
     val cy=h*(.21f+.04f*sin(i*2f))
     paint.shader=RadialGradient(cx,cy,w*.39f,0x55ffffff,0x00ffffff,Shader.TileMode.CLAMP)
     c.drawCircle(cx,cy,w*.39f,paint)
    }
    paint.shader=null
   }finally{surfaceHolder.unlockCanvasAndPost(c)}
   if(show)timer.postDelayed(this,66)
  }
 }
}

class DailyWidget:AppWidgetProvider(){
 override fun onReceive(c:Context,intent:Intent){
  if(intent.action!="dev.charanbalaji.gallerie.APPLY" && intent.action!=AppWidgetManager.ACTION_APPWIDGET_UPDATE){super.onReceive(c,intent);return}
  val finish=goAsync()
  Thread{
   try{
    val rows=org.json.JSONArray(c.assets.open("flutter_assets/assets/catalog.json").bufferedReader().use{it.readText()})
    val ids=(0 until rows.length()).map{rows.getJSONObject(it).getString("key")}.sorted()
    val d=java.time.temporal.ChronoUnit.DAYS.between(java.time.LocalDate.of(2025,3,20),java.time.LocalDate.now()).toInt()
    val path="flutter_assets/assets/photos/"+ids[(d+d/ids.size*3)%ids.size]+".jpg"
    if(intent.action=="dev.charanbalaji.gallerie.APPLY"){
     val f=File(c.cacheDir,"widget.jpg")
     c.assets.open(path).use{src->f.outputStream().use{src.copyTo(it)}}
     install(c,f,1)
    }else{
     val b=c.assets.open(path).use{BitmapFactory.decodeStream(it,null,BitmapFactory.Options().apply{inSampleSize=4})}
     val v=RemoteViews(c.packageName,R.layout.daily)
     v.setImageViewBitmap(R.id.art,b)
     v.setOnClickPendingIntent(R.id.set_daily,PendingIntent.getBroadcast(c,8,Intent(c,DailyWidget::class.java).setAction("dev.charanbalaji.gallerie.APPLY"),PendingIntent.FLAG_IMMUTABLE))
     AppWidgetManager.getInstance(c).updateAppWidget(ComponentName(c,DailyWidget::class.java),v)
    }
   }catch(e:Exception){Handler(Looper.getMainLooper()).post{Toast.makeText(c,"Open Gallerie to set the wallpaper",Toast.LENGTH_SHORT).show()}}
   finally{finish.finish()}
  }.start()
 }
}
