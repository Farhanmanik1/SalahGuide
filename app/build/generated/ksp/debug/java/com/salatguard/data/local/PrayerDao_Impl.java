package com.salatguard.data.local;

import android.database.Cursor;
import android.os.CancellationSignal;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.room.CoroutinesRoom;
import androidx.room.EntityInsertionAdapter;
import androidx.room.RoomDatabase;
import androidx.room.RoomSQLiteQuery;
import androidx.room.SharedSQLiteStatement;
import androidx.room.util.CursorUtil;
import androidx.room.util.DBUtil;
import androidx.sqlite.db.SupportSQLiteStatement;
import com.salatguard.data.local.entity.PrayerScheduleEntity;
import java.lang.Class;
import java.lang.Exception;
import java.lang.Object;
import java.lang.Override;
import java.lang.String;
import java.lang.SuppressWarnings;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.Callable;
import javax.annotation.processing.Generated;
import kotlin.Unit;
import kotlin.coroutines.Continuation;

@Generated("androidx.room.RoomProcessor")
@SuppressWarnings({"unchecked", "deprecation"})
public final class PrayerDao_Impl implements PrayerDao {
  private final RoomDatabase __db;

  private final EntityInsertionAdapter<PrayerScheduleEntity> __insertionAdapterOfPrayerScheduleEntity;

  private final SharedSQLiteStatement __preparedStmtOfDeleteOlderThan;

  public PrayerDao_Impl(@NonNull final RoomDatabase __db) {
    this.__db = __db;
    this.__insertionAdapterOfPrayerScheduleEntity = new EntityInsertionAdapter<PrayerScheduleEntity>(__db) {
      @Override
      @NonNull
      protected String createQuery() {
        return "INSERT OR REPLACE INTO `prayer_schedules` (`dateStr`,`fajr`,`dhuhr`,`asr`,`maghrib`,`isha`,`timezone`,`latitude`,`longitude`,`calcMethod`,`fetchedAtEpochMs`) VALUES (?,?,?,?,?,?,?,?,?,?,?)";
      }

      @Override
      protected void bind(@NonNull final SupportSQLiteStatement statement,
          @NonNull final PrayerScheduleEntity entity) {
        statement.bindString(1, entity.getDateStr());
        statement.bindString(2, entity.getFajr());
        statement.bindString(3, entity.getDhuhr());
        statement.bindString(4, entity.getAsr());
        statement.bindString(5, entity.getMaghrib());
        statement.bindString(6, entity.getIsha());
        statement.bindString(7, entity.getTimezone());
        statement.bindDouble(8, entity.getLatitude());
        statement.bindDouble(9, entity.getLongitude());
        statement.bindLong(10, entity.getCalcMethod());
        statement.bindLong(11, entity.getFetchedAtEpochMs());
      }
    };
    this.__preparedStmtOfDeleteOlderThan = new SharedSQLiteStatement(__db) {
      @Override
      @NonNull
      public String createQuery() {
        final String _query = "DELETE FROM prayer_schedules WHERE dateStr < ?";
        return _query;
      }
    };
  }

  @Override
  public Object insert(final PrayerScheduleEntity entity,
      final Continuation<? super Unit> $completion) {
    return CoroutinesRoom.execute(__db, true, new Callable<Unit>() {
      @Override
      @NonNull
      public Unit call() throws Exception {
        __db.beginTransaction();
        try {
          __insertionAdapterOfPrayerScheduleEntity.insert(entity);
          __db.setTransactionSuccessful();
          return Unit.INSTANCE;
        } finally {
          __db.endTransaction();
        }
      }
    }, $completion);
  }

  @Override
  public Object deleteOlderThan(final String dateStr,
      final Continuation<? super Unit> $completion) {
    return CoroutinesRoom.execute(__db, true, new Callable<Unit>() {
      @Override
      @NonNull
      public Unit call() throws Exception {
        final SupportSQLiteStatement _stmt = __preparedStmtOfDeleteOlderThan.acquire();
        int _argIndex = 1;
        _stmt.bindString(_argIndex, dateStr);
        try {
          __db.beginTransaction();
          try {
            _stmt.executeUpdateDelete();
            __db.setTransactionSuccessful();
            return Unit.INSTANCE;
          } finally {
            __db.endTransaction();
          }
        } finally {
          __preparedStmtOfDeleteOlderThan.release(_stmt);
        }
      }
    }, $completion);
  }

  @Override
  public Object getByDate(final String dateStr,
      final Continuation<? super PrayerScheduleEntity> $completion) {
    final String _sql = "SELECT * FROM prayer_schedules WHERE dateStr = ? LIMIT 1";
    final RoomSQLiteQuery _statement = RoomSQLiteQuery.acquire(_sql, 1);
    int _argIndex = 1;
    _statement.bindString(_argIndex, dateStr);
    final CancellationSignal _cancellationSignal = DBUtil.createCancellationSignal();
    return CoroutinesRoom.execute(__db, false, _cancellationSignal, new Callable<PrayerScheduleEntity>() {
      @Override
      @Nullable
      public PrayerScheduleEntity call() throws Exception {
        final Cursor _cursor = DBUtil.query(__db, _statement, false, null);
        try {
          final int _cursorIndexOfDateStr = CursorUtil.getColumnIndexOrThrow(_cursor, "dateStr");
          final int _cursorIndexOfFajr = CursorUtil.getColumnIndexOrThrow(_cursor, "fajr");
          final int _cursorIndexOfDhuhr = CursorUtil.getColumnIndexOrThrow(_cursor, "dhuhr");
          final int _cursorIndexOfAsr = CursorUtil.getColumnIndexOrThrow(_cursor, "asr");
          final int _cursorIndexOfMaghrib = CursorUtil.getColumnIndexOrThrow(_cursor, "maghrib");
          final int _cursorIndexOfIsha = CursorUtil.getColumnIndexOrThrow(_cursor, "isha");
          final int _cursorIndexOfTimezone = CursorUtil.getColumnIndexOrThrow(_cursor, "timezone");
          final int _cursorIndexOfLatitude = CursorUtil.getColumnIndexOrThrow(_cursor, "latitude");
          final int _cursorIndexOfLongitude = CursorUtil.getColumnIndexOrThrow(_cursor, "longitude");
          final int _cursorIndexOfCalcMethod = CursorUtil.getColumnIndexOrThrow(_cursor, "calcMethod");
          final int _cursorIndexOfFetchedAtEpochMs = CursorUtil.getColumnIndexOrThrow(_cursor, "fetchedAtEpochMs");
          final PrayerScheduleEntity _result;
          if (_cursor.moveToFirst()) {
            final String _tmpDateStr;
            _tmpDateStr = _cursor.getString(_cursorIndexOfDateStr);
            final String _tmpFajr;
            _tmpFajr = _cursor.getString(_cursorIndexOfFajr);
            final String _tmpDhuhr;
            _tmpDhuhr = _cursor.getString(_cursorIndexOfDhuhr);
            final String _tmpAsr;
            _tmpAsr = _cursor.getString(_cursorIndexOfAsr);
            final String _tmpMaghrib;
            _tmpMaghrib = _cursor.getString(_cursorIndexOfMaghrib);
            final String _tmpIsha;
            _tmpIsha = _cursor.getString(_cursorIndexOfIsha);
            final String _tmpTimezone;
            _tmpTimezone = _cursor.getString(_cursorIndexOfTimezone);
            final double _tmpLatitude;
            _tmpLatitude = _cursor.getDouble(_cursorIndexOfLatitude);
            final double _tmpLongitude;
            _tmpLongitude = _cursor.getDouble(_cursorIndexOfLongitude);
            final int _tmpCalcMethod;
            _tmpCalcMethod = _cursor.getInt(_cursorIndexOfCalcMethod);
            final long _tmpFetchedAtEpochMs;
            _tmpFetchedAtEpochMs = _cursor.getLong(_cursorIndexOfFetchedAtEpochMs);
            _result = new PrayerScheduleEntity(_tmpDateStr,_tmpFajr,_tmpDhuhr,_tmpAsr,_tmpMaghrib,_tmpIsha,_tmpTimezone,_tmpLatitude,_tmpLongitude,_tmpCalcMethod,_tmpFetchedAtEpochMs);
          } else {
            _result = null;
          }
          return _result;
        } finally {
          _cursor.close();
          _statement.release();
        }
      }
    }, $completion);
  }

  @Override
  public Object getAll(final Continuation<? super List<PrayerScheduleEntity>> $completion) {
    final String _sql = "SELECT * FROM prayer_schedules ORDER BY dateStr DESC";
    final RoomSQLiteQuery _statement = RoomSQLiteQuery.acquire(_sql, 0);
    final CancellationSignal _cancellationSignal = DBUtil.createCancellationSignal();
    return CoroutinesRoom.execute(__db, false, _cancellationSignal, new Callable<List<PrayerScheduleEntity>>() {
      @Override
      @NonNull
      public List<PrayerScheduleEntity> call() throws Exception {
        final Cursor _cursor = DBUtil.query(__db, _statement, false, null);
        try {
          final int _cursorIndexOfDateStr = CursorUtil.getColumnIndexOrThrow(_cursor, "dateStr");
          final int _cursorIndexOfFajr = CursorUtil.getColumnIndexOrThrow(_cursor, "fajr");
          final int _cursorIndexOfDhuhr = CursorUtil.getColumnIndexOrThrow(_cursor, "dhuhr");
          final int _cursorIndexOfAsr = CursorUtil.getColumnIndexOrThrow(_cursor, "asr");
          final int _cursorIndexOfMaghrib = CursorUtil.getColumnIndexOrThrow(_cursor, "maghrib");
          final int _cursorIndexOfIsha = CursorUtil.getColumnIndexOrThrow(_cursor, "isha");
          final int _cursorIndexOfTimezone = CursorUtil.getColumnIndexOrThrow(_cursor, "timezone");
          final int _cursorIndexOfLatitude = CursorUtil.getColumnIndexOrThrow(_cursor, "latitude");
          final int _cursorIndexOfLongitude = CursorUtil.getColumnIndexOrThrow(_cursor, "longitude");
          final int _cursorIndexOfCalcMethod = CursorUtil.getColumnIndexOrThrow(_cursor, "calcMethod");
          final int _cursorIndexOfFetchedAtEpochMs = CursorUtil.getColumnIndexOrThrow(_cursor, "fetchedAtEpochMs");
          final List<PrayerScheduleEntity> _result = new ArrayList<PrayerScheduleEntity>(_cursor.getCount());
          while (_cursor.moveToNext()) {
            final PrayerScheduleEntity _item;
            final String _tmpDateStr;
            _tmpDateStr = _cursor.getString(_cursorIndexOfDateStr);
            final String _tmpFajr;
            _tmpFajr = _cursor.getString(_cursorIndexOfFajr);
            final String _tmpDhuhr;
            _tmpDhuhr = _cursor.getString(_cursorIndexOfDhuhr);
            final String _tmpAsr;
            _tmpAsr = _cursor.getString(_cursorIndexOfAsr);
            final String _tmpMaghrib;
            _tmpMaghrib = _cursor.getString(_cursorIndexOfMaghrib);
            final String _tmpIsha;
            _tmpIsha = _cursor.getString(_cursorIndexOfIsha);
            final String _tmpTimezone;
            _tmpTimezone = _cursor.getString(_cursorIndexOfTimezone);
            final double _tmpLatitude;
            _tmpLatitude = _cursor.getDouble(_cursorIndexOfLatitude);
            final double _tmpLongitude;
            _tmpLongitude = _cursor.getDouble(_cursorIndexOfLongitude);
            final int _tmpCalcMethod;
            _tmpCalcMethod = _cursor.getInt(_cursorIndexOfCalcMethod);
            final long _tmpFetchedAtEpochMs;
            _tmpFetchedAtEpochMs = _cursor.getLong(_cursorIndexOfFetchedAtEpochMs);
            _item = new PrayerScheduleEntity(_tmpDateStr,_tmpFajr,_tmpDhuhr,_tmpAsr,_tmpMaghrib,_tmpIsha,_tmpTimezone,_tmpLatitude,_tmpLongitude,_tmpCalcMethod,_tmpFetchedAtEpochMs);
            _result.add(_item);
          }
          return _result;
        } finally {
          _cursor.close();
          _statement.release();
        }
      }
    }, $completion);
  }

  @NonNull
  public static List<Class<?>> getRequiredConverters() {
    return Collections.emptyList();
  }
}
