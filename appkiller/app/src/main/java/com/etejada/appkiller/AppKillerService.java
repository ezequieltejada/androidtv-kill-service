package com.etejada.appkiller;

import android.accessibilityservice.AccessibilityService;
import android.util.Log;
import android.view.accessibility.AccessibilityEvent;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.util.ArrayList;
import java.util.List;

public class AppKillerService extends AccessibilityService {

    private static final String TAG = "AppKillerService";
    private static final String CONFIG_PATH = "/sdcard/appkiller/rules.json";

    private String lastForeground = "";

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        if (event == null || event.getEventType() != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return;
        }

        CharSequence packageNameCs = event.getPackageName();
        if (packageNameCs == null) {
            return;
        }

        String packageName = packageNameCs.toString();

        // Avoid re-triggering for the same foreground app
        if (packageName.equals(lastForeground)) {
            return;
        }

        lastForeground = packageName;
        Log.d(TAG, "Foreground changed to: " + packageName);

        // Reload rules from JSON config every time
        List<String> killList = getKillListForTrigger(packageName);
        if (killList == null || killList.isEmpty()) {
            return;
        }

        Log.d(TAG, "Trigger matched: " + packageName + ", killing " + killList.size() + " apps");

        for (String target : killList) {
            forceStop(target);
        }
    }

    @Override
    public void onInterrupt() {
        Log.w(TAG, "Service interrupted");
    }

    private List<String> getKillListForTrigger(String trigger) {
        try {
            File file = new File(CONFIG_PATH);
            if (!file.exists()) {
                Log.w(TAG, "Config file not found: " + CONFIG_PATH);
                return null;
            }

            StringBuilder sb = new StringBuilder();
            BufferedReader reader = new BufferedReader(new FileReader(file));
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line);
            }
            reader.close();

            JSONObject config = new JSONObject(sb.toString());
            JSONArray rules = config.getJSONArray("rules");

            for (int i = 0; i < rules.length(); i++) {
                JSONObject rule = rules.getJSONObject(i);
                if (trigger.equals(rule.getString("trigger"))) {
                    JSONArray killArray = rule.getJSONArray("kill");
                    List<String> killList = new ArrayList<>();
                    for (int j = 0; j < killArray.length(); j++) {
                        killList.add(killArray.getString(j));
                    }
                    return killList;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Error reading config: " + e.getMessage());
        }
        return null;
    }

    private void forceStop(String packageName) {
        try {
            Log.d(TAG, "Force-stopping: " + packageName);
            Runtime.getRuntime().exec(new String[]{"am", "force-stop", packageName});
        } catch (Exception e) {
            Log.e(TAG, "Error force-stopping " + packageName + ": " + e.getMessage());
        }
    }
}
