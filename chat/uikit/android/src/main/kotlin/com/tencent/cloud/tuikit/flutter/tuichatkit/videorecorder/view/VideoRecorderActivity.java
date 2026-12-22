// Copyright (c) 2022 Tencent. All rights reserved.
// Author: eddardliu

package com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.view;
import android.content.pm.ActivityInfo;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import androidx.fragment.app.Fragment;
import com.tencent.cloud.tuikit.flutter.tuichatkit.R;
import com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.utils.VideoRecorderResourceUtils;
import com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.view.preview.PicturePreviewFragment;

public class VideoRecorderActivity extends AppCompatActivity {

    private final String TAG = VideoRecorderActivity.class.getSimpleName() + "_" + hashCode();

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        Log.i(TAG, "onCreate");
        VideoRecorderResourceUtils.setContext(this);
        super.onCreate(savedInstanceState);
        setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT);
        initStatusBar();
        setContentView(R.layout.video_recorder_activity);
        VideoRecorderFragment fragment = new VideoRecorderFragment(this);
        fragment.setArguments(getIntent().getExtras());
        getSupportFragmentManager()
                .beginTransaction()
                .add(R.id.fl_record_fragment_container, fragment)
                .commit();
    }

    private void initStatusBar() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Window window = getWindow();
            window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS);
            window.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR
                    | View.SYSTEM_UI_FLAG_LOW_PROFILE
                    | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_LAYOUT_STABLE);
            window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS);
            window.setStatusBarColor(Color.TRANSPARENT);
        }
    }

    @SuppressWarnings("deprecation")
    public void applyPicturePreviewSystemBars() {
        Window window = getWindow();
        if (window == null) {
            return;
        }
        window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN
                | WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS
                | WindowManager.LayoutParams.FLAG_TRANSLUCENT_NAVIGATION);
        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS);
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            int flags = window.getDecorView().getSystemUiVisibility();
            flags &= ~(View.SYSTEM_UI_FLAG_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_IMMERSIVE
                    | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    | View.SYSTEM_UI_FLAG_LOW_PROFILE);
            window.getDecorView().setSystemUiVisibility(flags);
        }
        WindowCompat.setDecorFitsSystemWindows(window, false);
        window.setStatusBarColor(Color.TRANSPARENT);
        window.setNavigationBarColor(Color.TRANSPARENT);
        WindowInsetsControllerCompat controller =
                WindowCompat.getInsetsController(window, window.getDecorView());
        controller.setAppearanceLightStatusBars(false);
        controller.setAppearanceLightNavigationBars(false);
        controller.show(WindowInsetsCompat.Type.navigationBars());
    }

    public void restoreRecorderSystemBars() {
        Window window = getWindow();
        if (window == null) {
            return;
        }
        window.getDecorView().post(() -> {
            if (!isFinishing() && !isDestroyed() && !isPicturePreviewVisible()) {
                initStatusBar();
            }
        });
    }

    private boolean isPicturePreviewVisible() {
        Fragment current = getSupportFragmentManager()
                .findFragmentById(R.id.fl_record_fragment_container);
        return current instanceof PicturePreviewFragment;
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (isPicturePreviewVisible()) {
            applyPicturePreviewSystemBars();
        } else {
            initStatusBar();
        }
    }
}