package com.etejada.appkiller;

import android.app.Activity;
import android.os.Bundle;

public class DummyActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // No UI needed — just finish immediately
        finish();
    }
}
