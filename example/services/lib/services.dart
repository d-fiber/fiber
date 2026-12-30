// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

library;

export 'package:fiber_app_services/fiber_app_services.dart'
    show
        AppInfo,
        CrashGroup,
        DeviceBattery,
        DeviceMemory,
        DeviceNetwork,
        FunnelReport,
        JobInfo,
        MediaKind,
        MediaUsage,
        MethodTiming,
        PermissionStatus,
        ServiceCall,
        ThermalState;
export 'package:services/gen/services.g.dart';
export 'package:services/models/backup/backup.dart';
export 'package:services/models/backup/backup_corrupted_error.dart';
export 'package:services/models/backup/backup_missing_error.dart';
export 'package:services/models/cloud/push_outcome.dart';
export 'package:services/models/cloud/remote_rejection.dart';
export 'package:services/models/cloud/sync_result.dart';
export 'package:services/models/cloud/sync_skip_reason.dart';
export 'package:services/models/tasks/cost.dart';
export 'package:services/models/tasks/project.dart';
export 'package:services/models/tasks/project_color.dart';
export 'package:services/models/tasks/project_id.dart';
export 'package:services/models/tasks/task.dart';
export 'package:services/models/tasks/task_draft.dart';
export 'package:services/models/tasks/task_id.dart';
export 'package:services/models/tasks/task_priority.dart';
export 'package:services/models/tasks/task_snapshot.dart';
export 'package:services/models/tasks/task_sort.dart';
export 'package:services/models/tasks/task_title_empty_error.dart';
export 'package:services/src/backup/backup_service.dart' show BackupService;
export 'package:services/src/cloud/sync_service.dart' show SyncService;
export 'package:services/src/device/device_service.dart' show DeviceService;
export 'package:services/src/insights/insight_service.dart' show InsightService;
export 'package:services/src/storage/storage_service.dart' show StorageService;
export 'package:services/src/tasks/task_service.dart' show TaskService;
