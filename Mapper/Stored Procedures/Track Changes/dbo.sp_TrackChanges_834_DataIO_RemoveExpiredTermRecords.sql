CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_RemoveExpiredTermRecords 
         ( 
         @intClientID as int, 
         @intJobID as int 
         ) 
 
AS 
 
 
/****************************************************************** 
Purpose : This procedure will read registry keys for expired term records 
 
Inputs  :   ClientID 
   JobID 
 
Returns :   None 
 
Authors : Bobby Viall   10/13/2010 
 
History : Bobby Viall   02/22/2011 
         Added logic for SendTermsTwice registry key 
 
   Bobby Viall   09/27/2011 
         Tightened the joins by adding OptionBAFFCode 
 
Notes : 
 
*******************************************************************/ 
 
SET NOCOUNT ON 
 
DECLARE @intError  int 
DECLARE @varMessage  varchar(255) 
DECLARE @varSPName  varchar(50) 
 
DECLARE @varStoredProc varchar(200) 
DECLARE @varLogMsg  varchar(500) 
 
 
/******************************************************************************************************************************************** 
 SendNoTermsPast Registry Key - Code will send terms that are the same as or newer than the date passed in this job registry key. 
 Example: SendNoTermsPast = 1/1/2004  - Sends terms dated 1/1/2004 or more recent 
    SendNoTermsPast = NULL - no logic applied 
********************************************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendNoTermsPast' 
 
 DECLARE @SendNoTermsPast varchar(60) 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendNoTermsPast', 
        @SendNoTermsPast OUTPUT 
 
 SET @SendNoTermsPast = IsNull(@SendNoTermsPast, '') 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF IsDate(@SendNoTermsPast) = 1 
  BEGIN 
   -- Mark HD for any records that have DTP*349 older than RegistryKey date 
   SET @varLogMsg = 'SendNoTermsPast: Mark HD for any records that have DTP*349 older than RegistryKey date' 
 
   UPDATE HD 
   SET  IncludeInFile = 89 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID 
    AND HD.MemberID            = DTP.MemberID 
    AND HD.mapJobID            = DTP.mapJobID 
    AND HD.mapDirectionFlag          = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode 
   INNER JOIN  ArchiveDataIO834DTP ArcDTP 
    ON HD.MemberID            = ArcDTP.MemberID 
    AND HD.mapJobID            = ArcDTP.mapJobID 
    AND HD.mapDirectionFlag          = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID          = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')      = '' 
   WHERE HD.mapJobID            = @intJobID 
    AND HD.mapDirectionFlag          = 0 
    AND DTP.DTP01_Date_Time_Qualifier       = '349' 
    AND DTP.DTP03_Date_Time_Period        IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period       IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period        = ArcDTP.DTP03_Date_Time_Period   -- show changed term records 
    AND Cast(DTP.DTP03_Date_Time_Period as datetime)   < Cast(@SendNoTermsPast as datetime) -- RegistryKey date 
    AND IsNull(ArcDTP.IncludeInFile,0)       != 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendNoTermsPast: Send change to entire 2300 Loop' 
 
   UPDATE DTP 
   SET  IncludeInFile  = 89 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 89 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /************************************************************************************************************************************* 
    Mark INS for any records that have *ALL* HD segments turned off (i.e., no current coverage). 
    (Note: If only some HD segments are not being sent because they are past the RegistryKey date, but one or more HD 
    segments are still "good", we don't want to remove the entire transaction, so this logic shouldn't apply.) 
   *************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendNoTermsPast: Mark INS for any records that have *ALL* HD segments turned off' 
 
   UPDATE INS 
   SET  IncludeInFile   = 89 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN ( SELECT DISTINCT MemberID -- Any HD segment is 89 
                    FROM DataIO834HD 
                    WHERE mapJobID   = @intJobID 
                     AND mapDirectionFlag = 0 
                     AND IncludeInFile  = 89 ) 
              AND MemberID NOT IN (SELECT DISTINCT MemberID -- One or more HD segments is NOT 89 
                    FROM DataIO834HD 
                    WHERE mapJobID   = @intJobID 
                     AND mapDirectionFlag = 0 
                     AND IncludeinFile  != 89 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*357 Date older than the RegistryKey date. 
    (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member. If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendNoTermsPast: Mark INS for records that have a DTP*357 Date older than the RegistryKey date' 
 
   UPDATE  INS 
   SET  IncludeInFile         = 89 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID         = DTP.mapJobID 
    AND INS.mapDirectionFlag       = DTP.mapDirectionFlag 
    AND INS.MemberID         = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID         = ArcDTP.MemberID 
    AND INS.mapJobID         = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag       = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID        = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')    = '' 
   WHERE INS.mapJobID         = @intJobID 
    AND INS.mapDirectionFlag       = 0 
    AND DTP.DTP01_Date_Time_Qualifier     = '357' 
    AND DTP.DTP03_Date_Time_Period      IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period     IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period      = ArcDTP.DTP03_Date_Time_Period   -- Show changed term records 
    AND Cast(DTP.DTP03_Date_Time_Period as datetime) < Cast(@SendNoTermsPast as datetime) -- RegistryKey date 
    AND IsNull(ArcDTP.IncludeInFile,0)     != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 88 
   SET @varLogMsg = 'SendNoTermsPast: Remove entire transaction from the file where INS.IncludeInFile = 88' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               89 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
  END 
/******************************** 
 End SendNoTermsPast Code 
********************************/ 
 
 
 
/**************************************************************************************************************************************** 
 SendTermsOnce Registry Key - Code will send terms once when SendTermsOnce = 1 
 Note: This was added due to the DaysToSendTerms registry key not working for future effective terminations when DaysToSendTerms = 1 
****************************************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendTermsOnce' 
 
 DECLARE @SendTermsOnce int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendTermsOnce', 
        @SendTermsOnce OUTPUT 
 
 SET @SendTermsOnce = IsNull(@SendTermsOnce, 0) 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF @SendTermsOnce = 1 
  BEGIN 
    -- Mark HD for any records that have DTP*349 older than RegistryKey date 
    SET @varLogMsg = 'SendTermsOnce: Mark HD for any records that have DTP*349 older than RegistryKey date' 
 
    UPDATE HD 
    SET IncludeInFile = 88 
    FROM DataIO834HD HD 
    INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID 
    AND HD.MemberID            = DTP.MemberID 
    AND HD.mapJobID            = DTP.mapJobID 
    AND HD.mapDirectionFlag          = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON HD.MemberID            = ArcDTP.MemberID 
    AND HD.mapJobID            = ArcDTP.mapJobID 
    AND HD.mapDirectionFlag          = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID          = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')      = '' 
   WHERE HD.mapJobID            = @intJobID 
    AND HD.mapDirectionFlag          = 0 
    AND DTP.DTP01_Date_Time_Qualifier       = '349' 
    AND DTP.DTP03_Date_Time_Period        IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period       IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period        = ArcDTP.DTP03_Date_Time_Period  -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)       != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendTermsOnce: Send change to entire 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 88 
   FROM DataIO834HD HD 
INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 88 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /************************************************************************************************************************************* 
    Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
    (Note: If only some HD segments are not being sent because they are past the RegistryKey date, but one or more HD 
    segments is still "good", we don't want to remove the entire transaction, so this logic shouldn't apply.) 
   *************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsOnce: Send change to entire 2300 Loop' 
 
   UPDATE INS 
   SET  IncludeInFile  = 88 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID  -- Any HD segment is 88 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 88  ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID  -- One or more HD segments is NOT 88 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 88 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*357 Date older than the RegistryKey date. 
    (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member. If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsOnce: Send change to entire 2300 Loop' 
 
   UPDATE  INS 
   SET  IncludeInFile      = 88 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID      = DTP.mapJobID 
    AND INS.mapDirectionFlag    = DTP.mapDirectionFlag 
    AND INS.MemberID      = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID      = ArcDTP.MemberID 
    AND INS.mapJobID      = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag    = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID     = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'') = '' 
   WHERE INS.mapJobID      = @intJobID 
    AND INS.mapDirectionFlag    = 0 
    AND DTP.DTP01_Date_Time_Qualifier  = '357' 
    AND DTP.DTP03_Date_Time_Period   IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period  IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period   = ArcDTP.DTP03_Date_Time_Period  -- show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)  != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*337 Date older than the RegistryKey date. 
    (Note: DTP*337 in Loop 2000 is "Employment End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member.  If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsOnce: Send change to entire 2300 Loop' 
 
   UPDATE  INS 
   SET  IncludeInFile      = 88 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID      = DTP.mapJobID 
    AND INS.mapDirectionFlag    = DTP.mapDirectionFlag 
    AND INS.MemberID      = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID      = ArcDTP.MemberID 
    AND INS.mapJobID      = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag    = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID     = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'') = '' 
   WHERE INS.mapJobID      = @intJobID 
    AND INS.mapDirectionFlag    = 0 
    AND DTP.DTP01_Date_Time_Qualifier  = '337' 
    AND DTP.DTP03_Date_Time_Period   IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period  IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period   = ArcDTP.DTP03_Date_Time_Period -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)  != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 88 
   SET @varLogMsg = 'SendTermsOnce: Remove entire transaction from the file where INS.IncludeInFile = 88' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               88 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
  END 
/******************************** 
 End SendTermsOnce Code 
********************************/ 
 
 
 
 
 
/**************************************************************************************************************************************** 
 SendTermsTwice Registry Key - Code will send terms once when SendTermsTwice = 1 
 Note: This was added due to the DaysToSendTerms registry key not working for future effective terminations when DaysToSendTerms = 1 
****************************************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendTermsTwice' 
 
 DECLARE @SendTermsTwice int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendTermsTwice', 
        @SendTermsTwice OUTPUT 
 
 SET @SendTermsTwice = IsNull(@SendTermsTwice, 0) 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF @SendTermsTwice = 1 
  BEGIN 
    -- Mark HD for any records that have DTP*349 older than RegistryKey date 
    SET @varLogMsg = 'SendTermsTwice: Mark HD for any records that have DTP*349 older than RegistryKey date' 
 
    UPDATE HD 
    SET IncludeInFile = 82 
    FROM DataIO834HD HD 
    INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID 
    AND HD.MemberID            = DTP.MemberID 
    AND HD.mapJobID            = DTP.mapJobID 
    AND HD.mapDirectionFlag          = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON HD.MemberID            = ArcDTP.MemberID 
    AND HD.mapJobID            = ArcDTP.mapJobID 
    AND HD.mapDirectionFlag          = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID          = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')      = '' 
   WHERE HD.mapJobID            = @intJobID 
    AND HD.mapDirectionFlag          = 0 
    AND DTP.DTP01_Date_Time_Qualifier       = '349' 
    AND DTP.DTP03_Date_Time_Period        IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period       IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period        = ArcDTP.DTP03_Date_Time_Period  -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)       != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendTermsTwice: Send change to entire 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 88 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 88 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /************************************************************************************************************************************* 
    Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
    (Note: If only some HD segments are not being sent because they are past the RegistryKey date, but one or more HD 
    segments is still "good", we don't want to remove the entire transaction, so this logic shouldn't apply.) 
   *************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsTwice: Send change to entire 2300 Loop' 
 
   UPDATE INS 
   SET  IncludeInFile  = 88 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID  -- Any HD segment is 88 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 88  ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID  -- One or more HD segments is NOT 88 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 88 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*357 Date older than the RegistryKey date. 
    (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member. If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsTwice: Send change to entire 2300 Loop' 
 
   UPDATE  INS 
   SET  IncludeInFile      = 88 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID      = DTP.mapJobID 
    AND INS.mapDirectionFlag    = DTP.mapDirectionFlag 
    AND INS.MemberID      = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID      = ArcDTP.MemberID 
    AND INS.mapJobID      = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag    = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID     = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'') = '' 
   WHERE INS.mapJobID      = @intJobID 
    AND INS.mapDirectionFlag    = 0 
    AND DTP.DTP01_Date_Time_Qualifier  = '357' 
    AND DTP.DTP03_Date_Time_Period   IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period  IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period   = ArcDTP.DTP03_Date_Time_Period  -- show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)  != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*337 Date older than the RegistryKey date. 
    (Note: DTP*337 in Loop 2000 is "Employment End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member.  If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'SendTermsTwice: Send change to entire 2300 Loop' 
 
   UPDATE  INS 
   SET  IncludeInFile      = 88 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID      = DTP.mapJobID 
    AND INS.mapDirectionFlag    = DTP.mapDirectionFlag 
    AND INS.MemberID      = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID      = ArcDTP.MemberID 
    AND INS.mapJobID      = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag    = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID     = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'') = '' 
   WHERE INS.mapJobID      = @intJobID 
    AND INS.mapDirectionFlag    = 0 
    AND DTP.DTP01_Date_Time_Qualifier  = '337' 
    AND DTP.DTP03_Date_Time_Period   IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period  IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DTP.DTP03_Date_Time_Period   = ArcDTP.DTP03_Date_Time_Period -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)  != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 88 
   SET @varLogMsg = 'SendTermsTwice: Remove entire transaction from the file where INS.IncludeInFile = 88' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               88 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
  END 
/******************************** 
 End SendTermsTwice Code 
********************************/ 
 
 
 
 
/************************************************************************************************************************** 
 DaysToSendTerms Registry Key - 
  1)  If key = '1', then remove term records if they were sent in the previous file. 
  2)  If key > '1', then remove records whose term dates are older than the number of days specified by the key. 
     (i.e., if key = 31, remove all records with term dates older than 31 days.) 
**************************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: DaysToSendTerms' 
 
 DECLARE @DaysToSendTerms int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'DaysToSendTerms', 
        @DaysToSendTerms OUTPUT 
 
 SET @DaysToSendTerms = IsNull(@DaysToSendTerms, 0) 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF @DaysToSendTerms >= 1 
  BEGIN 
   -- Mark HD for any records that have DTP*349 older than RegistryKey date 
   SET @varLogMsg = 'DaysToSendTerms: Mark HD for any records that have DTP*349 older than RegistryKey date' 
 
   UPDATE HD 
   SET  IncludeInFile = 88 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT)  = HD.mapDMTableID 
    AND HD.MemberID             = DTP.MemberID 
    AND HD.mapJobID             = DTP.mapJobID 
    AND HD.mapDirectionFlag           = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode           = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode           = DTP.OptionBAFFCode 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON HD.MemberID             = ArcDTP.MemberID 
    AND HD.mapJobID             = ArcDTP.mapJobID 
    AND HD.mapDirectionFlag           = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID           = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')       = '' 
   WHERE HD.mapJobID             = @intJobID 
    AND HD.mapDirectionFlag           = 0 
    AND DTP.DTP01_Date_Time_Qualifier        = '349' 
    AND DTP.DTP03_Date_Time_Period         IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period        IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DateDiff(dd, DTP.DTP03_Date_Time_Period, GetDate())   > @DaysToSendTerms     -- RegistryKey days 
    AND DTP.DTP03_Date_Time_Period         = ArcDTP.DTP03_Date_Time_Period  -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)        != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'DaysToSendTerms: Send change to entire 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 88 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
 WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 88 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
    (Note: If only some HD segments are not being sent because they are past the RegistryKey date, but one or more HD 
    segments is still "good", we don't want to remove the entire transaction, so this logic shouldn't apply.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'DaysToSendTerms: Mark INS for any records who have *ALL* HD segments turned off' 
 
   UPDATE INS 
   SET  IncludeInFile = 88 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID -- Any HD segment is 88 
             FROM DataIO834HD 
             WHERE mapJobID    = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 88 ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 88 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   /******************************************************************************************************************************************* 
    Mark INS for records that have a DTP*357 Date older than the RegistryKey date. 
    (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by the carrier to mean that we want to terminate ALL coverage 
    for this member.  If this date exists and is older than the RegistryKey date, remove the entire transaction from the file.) 
   *******************************************************************************************************************************************/ 
   SET @varLogMsg = 'DaysToSendTerms: Mark INS for records that have a DTP*357 Date older than the RegistryKey date' 
 
   UPDATE  INS 
   SET  IncludeInFile          = 88 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON INS.mapJobID          = DTP.mapJobID 
    AND INS.mapDirectionFlag        = DTP.mapDirectionFlag 
    AND INS.MemberID          = DTP.MemberID 
   INNER JOIN ArchiveDataIO834DTP ArcDTP 
    ON INS.MemberID          = ArcDTP.MemberID 
    AND INS.mapJobID          = ArcDTP.mapJobID 
    AND INS.mapDirectionFlag        = ArcDTP.mapDirectionFlag 
    AND DTP.mapDMTableID         = ArcDTP.mapDMTableID 
    AND IsNull(ArcDTP.mapArchiveEndDate,'')     = '' 
   WHERE INS.mapJobID          = @intJobID 
    AND INS.mapDirectionFlag        = 0 
    AND DTP.DTP01_Date_Time_Qualifier      = '357' 
    AND DTP.DTP03_Date_Time_Period       IS NOT NULL 
    AND ArcDTP.DTP03_Date_Time_Period      IS NOT NULL  -- Send term date at least once, no matter how old the term date is 
    AND DateDiff(dd, DTP.DTP03_Date_Time_Period, GetDate()) > @DaysToSendTerms 
    AND DTP.DTP03_Date_Time_Period       = ArcDTP.DTP03_Date_Time_Period  -- Show changed term records 
    AND IsNull(ArcDTP.IncludeInFile,0)      != 90   -- Supports SendNoFutureTerms where these are marked as 90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 88 
   SET @varLogMsg = 'DaysToSendTerms: Remove entire transaction from the file where INS.IncludeInFile = 88' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               88 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
  END 
/******************************** 
 End DaysToSendTerms Code 
********************************/ 
 
 
/**************************************************************************************************************** 
 SendNoTerms Registry Key 
****************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendNoTerms' 
 
 DECLARE @SendNoTerms int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendNoTerms', 
        @SendNoTerms OUTPUT 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 IF ISNULL(@SendNoTerms, 0) = 1 
  BEGIN 
   -- Mark all HD loops with DTP*349 Term Dates 
   SET @varLogMsg = 'SendNoTerms: Mark all HD loops with DTP*349 Term Dates' 
 
   UPDATE HD 
   SET  IncludeInFile         = 89 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID 
    AND HD.MemberID            = DTP.MemberID 
    AND HD.mapJobID            = DTP.mapJobID 
    AND HD.mapDirectionFlag          = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode 
   WHERE HD.mapJobID            = @intJobID 
    AND HD.mapDirectionFlag          = 0 
    AND DTP.DTP01_Date_Time_Qualifier       = '349' 
    AND DTP.DTP03_Date_Time_Period        IS NOT NULL 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendNoTerms: Send change to entire 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 89 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 89 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark all INS records that do not contain any active HD loops 
   SET @varLogMsg = 'SendNoTerms: Mark all INS records that do not contain any active HD loops' 
 
   UPDATE INS 
   SET  IncludeInFile = 89 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID -- Any HD segment is 89 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 89 ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID -- One or more HD segments is NOT 89 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 89 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark INS records that have a DTP*357 date (Elig. End Date) 
   SET @varLogMsg = 'SendNoTerms: Mark INS records that have a DTP*357 date (Elig. End Date)' 
 
   UPDATE INS 
   SET  IncludeInFile     = 89 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON  INS.mapJobID     = DTP.mapJobID 
    AND INS.mapDirectionFlag   = DTP.mapDirectionFlag 
    AND INS.MemberID     = DTP.MemberID 
   WHERE INS.mapJobID     = @intJobID 
    AND INS.mapDirectionFlag   = 0 
    AND DTP.DTP01_Date_Time_Qualifier = '357' 
    AND DTP.DTP03_Date_Time_Period  IS NOT NULL 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 89 
   SET @varLogMsg = 'SendNoTerms: Remove entire transaction from the file where INS.IncludeInFile = 89' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               89 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
  END 
/******************************** 
 End SendNoTerms Code 
********************************/ 
 
 
/************************************************************************************************************************************* 
 SendNoFutureTerms Registry Key - When SendNoFutureTerms = 1 then any terminations greater than today's date will be surpressed 
*************************************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendNoFutureTerms' 
 
 DECLARE @SendNoFutureTerms int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendNoFutureTerms', 
        @SendNoFutureTerms OUTPUT 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF ISNULL(@SendNoFutureTerms, 0) = 1 
  BEGIN 
   -- Mark all HD loops with DTP*349 Term Dates 
   SET @varLogMsg = 'SendNoFutureTerms: Mark all HD loops with DTP*349 Term Dates' 
 
   UPDATE HD 
   SET  IncludeInFile         = 90 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID 
    AND HD.MemberID            = DTP.MemberID 
    AND HD.mapJobID            = DTP.mapJobID 
    AND HD.mapDirectionFlag          = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode 
   WHERE HD.mapJobID            = @intJobID 
    AND HD.mapDirectionFlag          = 0 
    AND DTP.DTP01_Date_Time_Qualifier       = '349' 
    AND DTP.DTP03_Date_Time_Period        IS NOT NULL 
    AND Cast(DTP.DTP03_Date_Time_Period as datetime)   > GetDate()  -- Future dated terms 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendNoFutureTerms: Send change to entire 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 90 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 90 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark all INS records that do not contain any active HD loops 
   SET @varLogMsg = 'SendNoFutureTerms: Mark all INS records that do not contain any active HD loops' 
 
   UPDATE INS 
   SET  IncludeInFile = 90 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID -- Any HD segment is 90 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 90 ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID -- One or more HD segments is NOT 90 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 90 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark INS records that have a DTP*357 date (Elig. End Date) 
   SET @varLogMsg = 'SendNoFutureTerms: Mark INS records that have a DTP*357 date (Elig. End Date)' 
 
   UPDATE  INS 
   SET  IncludeInFile         = 90 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON  INS.mapJobID         = DTP.mapJobID 
    AND INS.mapDirectionFlag       = DTP.mapDirectionFlag 
    AND INS.MemberID         = DTP.MemberID 
   WHERE INS.mapJobID         = @intJobID 
    AND INS.mapDirectionFlag       = 0 
    AND DTP.DTP01_Date_Time_Qualifier     = '357' 
    AND DTP.DTP03_Date_Time_Period      IS NOT NULL 
    AND Cast(DTP.DTP03_Date_Time_Period as datetime) > GetDate()  -- Future dated terms 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 90 
   SET @varLogMsg = 'SendNoFutureTerms: Remove entire transaction from the file where INS.IncludeInFile = 90' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               90 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
  END 
/******************************** 
 End SendNoFutureTerms Code 
********************************/ 
 
 
/**************************************************************************************************************** 
 SendNoFutureTermsPast Registry Key - Send no future terms past xx days - When SendNoFutureTermsPast >= 1 
 then any terminations which are xx days less than CoverageEndDate (future date) will be suppressed. 
****************************************************************************************************************/ 
SET @varLogMsg = 'Registry Key: SendNoFutureTermsPast' 
 
 DECLARE @SendNoFutureTermsPast int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'SendNoFutureTermsPast', 
        @SendNoFutureTermsPast OUTPUT 
 
 IF @@ERROR != 0 
  BEGIN 
   SET @intError = 1 
   GOTO ERRORHANDLER 
  END 
 
 
 IF ISNULL(@SendNoFutureTermsPast, 0) >= 1 
  BEGIN 
   -- Mark all HD loops with DTP*349 Term Dates 
   SET @varLogMsg = 'SendNoFutureTermsPast: Mark all HD loops with DTP*349 Term Dates' 
 
   UPDATE HD 
   SET  IncludeInFile               = 92 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT)     = HD.mapDMTableID 
    AND HD.MemberID                = DTP.MemberID 
    AND HD.mapJobID                = DTP.mapJobID 
    AND HD.mapDirectionFlag              = DTP.mapDirectionFlag 
    AND HD.ProductBAFFCode              = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode              = DTP.OptionBAFFCode 
   WHERE HD.mapJobID                = @intJobID 
    AND HD.mapDirectionFlag              = 0 
    AND DTP.DTP01_Date_Time_Qualifier           = '349' 
    AND DTP.DTP03_Date_Time_Period            IS NOT NULL 
    AND DateDiff(dd, GetDate(), Cast(DTP.DTP03_Date_Time_Period as datetime)) > @SendNoFutureTermsPast 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Send change to entire loop 2300 Loop 
   SET @varLogMsg = 'SendNoFutureTermsPast: Send change to entire loop 2300 Loop' 
 
   UPDATE  DTP 
   SET  IncludeInFile  = 92 
   FROM DataIO834HD HD 
   INNER JOIN DataIO834DTP DTP 
    ON  HD.mapJobID   = DTP.mapJobID 
    AND HD.mapDirectionFlag = DTP.mapDirectionFlag 
    AND HD.MemberID   = DTP.MemberID 
    AND HD.mapDMTableID  = dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) 
    AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
    AND HD.OptionBAFFCode = DTP.OptionBAFFCode 
   WHERE HD.mapJobID   = @intJobID 
    AND HD.mapDirectionFlag = 0 
    AND HD.IncludeInFile = 92 
    AND DTP.IncludeInFile = 1 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark all INS records that do not contain any active HD loops 
   SET @varLogMsg = 'SendNoFutureTermsPast: Mark all INS records that do not contain any active HD loops' 
 
   UPDATE INS 
   SET  IncludeInFile = 92 
   FROM DataIO834INS INS 
   WHERE INS.mapJobID   = @intJobID 
    AND INS.mapDirectionFlag = 0 
    AND INS.MemberID   IN ( SELECT DISTINCT MemberID 
             FROM DataIO834HD 
             WHERE mapJobID   = @intJobID 
              AND mapDirectionFlag = 0 
              AND MemberID IN (  SELECT DISTINCT MemberID -- Any HD segment is 92 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeInFile  = 92 ) 
              AND MemberID NOT IN ( SELECT DISTINCT MemberID -- One or more HD segments is NOT 92 
                     FROM DataIO834HD 
                     WHERE mapJobID   = @intJobID 
                      AND mapDirectionFlag = 0 
                      AND IncludeinFile  != 92 ) ) 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Mark INS records that have a DTP*357 date (Elig. End Date) 
   SET @varLogMsg = 'SendNoFutureTermsPast: Mark INS records that have a DTP*357 date (Elig. End Date)' 
 
   UPDATE  INS 
   SET  IncludeInFile         = 92 
   FROM DataIO834INS INS 
   INNER JOIN DataIO834DTP DTP 
    ON  INS.mapJobID         = DTP.mapJobID 
    AND INS.mapDirectionFlag       = DTP.mapDirectionFlag 
    AND INS.MemberID         = DTP.MemberID 
   WHERE INS.mapJobID         = @intJobID 
    AND INS.mapDirectionFlag       = 0 
    AND DTP.DTP01_Date_Time_Qualifier     = '357' 
    AND DTP.DTP03_Date_Time_Period      IS NOT NULL 
    AND Cast(DTP.DTP03_Date_Time_Period as datetime) > GetDate()  -- Future dated terms 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
 
   -- Remove entire transaction from the file where INS.IncludeInFile = 92 
   SET @varLogMsg = 'SendNoFutureTermsPast: Remove entire transaction from the file where INS.IncludeInFile = 92' 
 
   EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID, 
               @intJobID, 
               'DataIO834INS', 
               92 
 
   IF @@ERROR != 0 
    BEGIN 
     SET @intError = 1 
     GOTO ERRORHANDLER 
    END 
 
  END 
/************************************ 
 End SendNoFutureTermsPast Code 
************************************/ 
 
 
RETURN 
 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.' 
   END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
