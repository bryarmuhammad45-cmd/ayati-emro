#!/usr/bin/env bash
set -e

APP="android/app/src/main"
JAVA="$APP/java/com/bryar/ayatiemro"
RES="$APP/res"

mkdir -p "$JAVA" "$RES/layout" "$RES/xml"

cat > "$JAVA/AyahWidgetProvider.java" <<'EOF'
package com.bryar.ayatiemro;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.widget.RemoteViews;
import java.util.Calendar;

public class AyahWidgetProvider extends AppWidgetProvider {

    public static void updateWidget(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        ComponentName name = new ComponentName(context, AyahWidgetProvider.class);
        int[] ids = manager.getAppWidgetIds(name);

        SharedPreferences p = context.getSharedPreferences("AyahWidget", 0);

        String arabic = p.getString("arabic", "ئایەتی ئەمڕۆ");
        String meaning = p.getString("meaning", "بۆ بینینی ئایەتەکە ئەپەکە بکەرەوە");
        String surah = p.getString("surah", "");
        String number = p.getString("number", "");

        for (int id : ids) {
            RemoteViews views = new RemoteViews(context.getPackageName(),
                    R.layout.ayah_widget);

            views.setTextViewText(R.id.widget_arabic, arabic);
            views.setTextViewText(R.id.widget_meaning, meaning);
            views.setTextViewText(R.id.widget_reference, surah + " " + number);

            Intent open = context.getPackageManager()
                    .getLaunchIntentForPackage(context.getPackageName());

            if (open != null) {
                PendingIntent pi = PendingIntent.getActivity(
                        context, 0, open,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
                views.setOnClickPendingIntent(R.id.widget_root, pi);
            }

            manager.updateAppWidget(id, views);
        }
    }

    public static void schedule(Context context) {
        SharedPreferences p = context.getSharedPreferences("AyahWidget", 0);
        String time = p.getString("time", "08:00");

        String[] parts = time.split(":");
        int hour = Integer.parseInt(parts[0]);
        int minute = Integer.parseInt(parts[1]);

        Calendar cal = Calendar.getInstance();
        cal.set(Calendar.HOUR_OF_DAY, hour);
        cal.set(Calendar.MINUTE, minute);
        cal.set(Calendar.SECOND, 0);
        cal.set(Calendar.MILLISECOND, 0);

        if (cal.getTimeInMillis() <= System.currentTimeMillis()) {
            cal.add(Calendar.DAY_OF_YEAR, 1);
        }

        Intent intent = new Intent(context, AyahWidgetReceiver.class);
        PendingIntent pi = PendingIntent.getBroadcast(
                context, 2026, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        AlarmManager alarm = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (alarm != null) {
            alarm.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, cal.getTimeInMillis(), pi);
        }
    }

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        updateWidget(context);
        schedule(context);
    }
}
EOF

cat > "$JAVA/AyahWidgetReceiver.java" <<'EOF'
package com.bryar.ayatiemro;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class AyahWidgetReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AyahWidgetProvider.updateWidget(context);
        AyahWidgetProvider.schedule(context);
    }
}
EOF

cat > "$RES/layout/ayah_widget.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/widget_root"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:gravity="center"
    android:padding="16dp"
    android:background="#173C32">

    <TextView
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="﷽  ئایەتی ئەمڕۆ"
        android:textColor="#D6AD5C"
        android:textSize="16sp"
        android:textStyle="bold"
        android:layout_marginBottom="8dp"/>

    <TextView
        android:id="@+id/widget_arabic"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ"
        android:textColor="#FFFFFF"
        android:textSize="22sp"
        android:gravity="center"
        android:layout_marginBottom="8dp"/>

    <TextView
        android:id="@+id/widget_meaning"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="ئایەتەکە لێرە پیشان دەدرێت"
        android:textColor="#FFFFFF"
        android:textSize="14sp"
        android:gravity="center"/>

    <TextView
        android:id="@+id/widget_reference"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:textColor="#D6AD5C"
        android:textSize="12sp"
        android:gravity="center"
        android:layout_marginTop="8dp"/>
</LinearLayout>
EOF

cat > "$RES/xml/ayah_widget_info.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="250dp"
    android:minHeight="150dp"
    android:updatePeriodMillis="0"
    android:initialLayout="@layout/ayah_widget"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen"/>
EOF

echo "Widget files created."
