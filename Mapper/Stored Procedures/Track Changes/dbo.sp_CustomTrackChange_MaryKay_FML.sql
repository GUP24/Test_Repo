Create Procedure stage.sp_CustomTrackChange_MaryKay_FML ( 
 @intClientID  as int, 
 @intJobID   as int, 
 @intJobRunLogID  as int, 
 @intTestMode  as int, 
 @intAuditMode  as int, 
 @intTrackChanges as int) 
 
As Begin 
 
/****************************************************************** 
Purpose : 
 
Returns : None 
 
Authors : Ray Shannon 17-August-2016 
 
History : 
 
Notes : 
 
*******************************************************************/ 
 
 Declare @varStoredProc varchar(200) 
 Declare @varLogMsg  varchar(500) 
 Declare @vcRegValue  varchar(255) 
 Declare @varSPName  varchar(200) 
 Declare @varMessage  varchar(200) 
 Declare @varCount  Int 
 Declare @RunDate  DateTime 
 Declare @sRunDate  VarChar(8) 
 Declare @RowCount  Int 
 
 /* 
  DECLARE @intClientID  int 
  DECLARE @intJobID   int 
  DECLARE @intJobRunLogID int 
  DECLARE @intTestMode  int 
  DECLARE @intAuditMode  int 
  DECLARE @intTrackChanges int 
 
  SET  @intClientID  = 22054 
  SET  @intJobID   = 3060 
  SET  @intJobRunLogID = -1 
  SET  @intTestMode  = 0 
  SET  @intAuditMode  = 0 
  SET  @intTrackChanges = 1 
 */ 
 
 Set @varStoredProc = object_name(@@procid)
 
 Begin Try 
 
  If (@intTrackChanges=1) 
  Begin 
 
   /****************************************************************** 
     Set Run Date 
   *******************************************************************/ 
   Set @varLogMsg = 'Set Run Date' 
 
   Exec sp_mapGetDBRegValue @intClientID, 
         @intJobID, 
         'JobRunDate', 
         @vcRegValue OUTPUT 
 
   If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
   Begin 
    Set @runDate = GetDate() 
   End 
   Else 
   Begin 
    Set @runDate = Convert (DateTime, @vcRegValue) 
   End 
 
   Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
   Set @vcRegValue = NULL 
 
   Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
   /************************************************************************* 
   Error out Future Events.  #1 
 Notes: No future dates will be sent.  The begin date of the leave will be sent when it is equal 
   to or less than the reporting date. 
   *************************************************************************/ 
   Set  @varLogMsg = 'Error out Future Events' 
 
   Update D 
    Set mapErrorCode = 90, 
     Field40 = 98, 
     Field50 = @varLogMsg 
 From DataIOGenericFMLA D 
   Where D.mapJobID = @intJobID 
 And ISNULL(CAST (Field5 AS DATE),@runDate) > @runDate 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode In ('N','C') 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
   /************************************************************************* 
   Notes: If a new leave period is added as pending, AND  if we have already sent an approval, 
   we would not send a new row #4 
   *************************************************************************/ 
   Set  @varLogMsg = 'New Pending Period already Approved' 
 
   Update D 
    Set mapErrorCode = 91, 
  Field40 = 90, 
  Field50 = @varLogMsg 
   From DataIOGenericFMLA D 
--Inner Join ArchiveDataIOGenericFMLA A 
--    On A.mapJobId = D.mapJobId 
--    And A.Field2 = D.Field2 
--    And A.KeyField2 In ('LOA') 
--    And A.KeyField3 != 'PEN'                  --    And A.mapRecordType = 'D' 
--    And A.mapDirectionFlag = 0 
--    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
--   Where D.mapJobID = @intJobID 
--    And D.mapRecordType = 'D' 
--    And D.mapDirectionFlag = 0 
--    And D.mapErrorCode Is Null 
--    And D.mapActionCode In ('N') 
--    and d.KeyField3 = 'PEN' 
LEFT Join ArchiveDataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
 
    And A.Field2 = D.Field2 
    And A.KeyField2 In ('LOA','STD') 
    And A.KeyField3 != 'PEN' 
    And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
 
 
LEFT Join DataIOGenericFMLA A2 
    On A2.mapJobId = D.mapJobId 
    And A2.Field2 = D.Field2 
    And A2.KeyField2 In ('LOA','STD') 
    And A2.KeyField3 != 'PEN' 
    And A2.mapRecordType = 'D' 
    And A2.mapDirectionFlag = 0 
 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode In ('N') 
    and d.KeyField3 = 'PEN' 
    AND (A.Field2 = D.Field2 OR A2.Field2 = D.Field2) 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
  -- /************************************************************************* 
  -- Notes: If there is a new approved leave period that is just an extension of the existing leave, 
  -- AND the Action/Reason code is the same as the last row that was sent, no new row will be sent.  #5 
  -- *************************************************************************/ 
 
  --  Set  @varLogMsg = 'Error out extension on approved leave where no change in Action/Reason on Archive' 
  -- Update D 
  -- Set mapErrorCode = 92, 
  --Field40 = 97, 
  --Field50 = @varLogMsg 
  -- From DataIOGenericFMLA D 
  -- Inner Join ArchiveDataIOGenericFMLA A 
  --  On A.mapJobId = D.mapJobId 
  --  And A.Field2 = D.Field2 
  --  And A.KeyField2 = D.KeyField2 
  --  And A.KeyField3 = D.KeyField3 
  --  And A.mapRecordType = 'D' 
  --  And A.mapDirectionFlag = 0 
 
  -- Where D.mapJobID = @intJobID 
  --  And D.mapRecordType = 'D' 
  --  And D.mapDirectionFlag = 0 
  --  And D.mapErrorCode Is Null 
  --  And D.mapActionCode = 'N' 
  --  And D.KeyField2 In ('LOA') 
  --  And IsNull(D.Field1,'') = IsNull(A.Field1,'') 
  --  And IsNull(D.Field2,'') = IsNull(A.Field2,'') 
  --  And IsNull(D.Field3,'') = IsNull(A.Field3,'') 
  --  And IsNull(D.Field4,'') = IsNull(A.Field4,'') 
  --  And IsNull(D.Field6,'') = IsNull(A.Field6,'') 
  --  And IsNull(D.Field7,'') = IsNull(A.Field7,'') 
  --  And IsNull(D.Field8,'') = IsNull(A.Field8,'') 
  --  And IsNull(D.Field9,'') = IsNull(A.Field9,'') 
  --  AND (CAST(D.Field5 as Date) >= CAST(A.Field5 as DATE)) 
 
 
 
  -- Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
  -- Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /******************************************************************************************* 
   ***** Error out the Pregnany Related (MAT) coverage closure (DEN)if the employee 
   ***** goes into Bonding (PAR)coverage. Report the Bonfing Closure (DEN) - MAT..PAR..DEN 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Error out STD/STF if PLA/APF exists where enddate and effective date are equal' 
 
Update STF 
       Set mapErrorCode = 88 
 
      From DataIOGenericFMLA STF 
  Inner Join DataIOGenericFMLA APF 
On APF.mapJobId = STF.mapJobId 
     And APF.Field2 = STF.Field2 
     AND APF.KeyField2 in ('PLA') 
And APF.KeyField3 in ('APF') 
     AND STF.KeyField2 in ('STD') 
     And STF.KeyField3 in ('STF') 
     And APF.mapRecordType = 'D' 
     And APF.mapDirectionFlag = 0 
     And STF.mapErrorCode is null 
 
      Where STF.mapJobID = @intJobID 
  And STF.mapRecordType = 'D' 
  And STF.mapDirectionFlag = 0 
  And STF.mapErrorCode Is Null 
  And STF.mapActionCode in ('N','C') 
  And STF.KeyField3 In ('STF') 
  And STF.KeyField1 = APF.KeyField1 
  And STF.Field5 = APF.Field5 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
      /************************************************************************* 
   Notes: If there is a new approved leave period that is just an extension of the existing leave, 
   AND the Action/Reason code is the same as the last row that was sent, no new row will be sent, 
   and the last reported record was not a closure  #5 
   *************************************************************************/ 
 
    Set  @varLogMsg = 'Error out extension on approved leave where no change in Action/Reason on current File and update (field50) if a reopen' 
      Update D 
   Set mapErrorCode = 93, 
    field20 = case when AD.KeyField1 is not null then AD.Field5 end 
   From DataIOGenericFMLA D 
   Inner Join DataIOGenericFMLA D1 
    ON D1.mapJobId = D.mapJobId 
    AND D1.KeyField1 != D.KeyField1 
    AND D1.Field2 = D.Field2 
    AND D1.KeyField2 = D.KeyField2 
    AND D1.KeyField3 = D.KeyField3 
    AND D1.mapRecordType = 'D' 
 AND D1.mapDirectionFlag = 0 
    AND D1.mapErrorCode is null 
   Left Join ArchiveDataIOGenericFMLA AD 
    On AD.mapJobID = D.mapJobID 
 AND AD.Field2 = D.Field2 
 AND AD.mapErrorCode is null 
 AND (select MAX(mapDataChangeDate) 
  from ArchiveDataIOGenericFMLA 
  where mapJobID = D.mapJobId
  and D.mapJobID = @intjobID 
  and Field2 = D.field2) = AD.mapDataChangeDate 
 AND AD.KeyField2 in ('RFL','LOA') 
 AND AD.KeyField3 in ('RFL','DEN','CNL') 
 
 
   Where 
   D.mapJobID = @intjobID and

   D.KeyField1 != (Select MIN(D2.KeyField1)From DataIOGenericFMLA D2 
       Where D2.mapJobId = D.mapJobId 
        And D2.Field2 = D.Field2 
  And D2.KeyField2 = D.KeyField2 
        And D2.KeyField3 = D.KeyField3 
        And D2.mapRecordType = 'D' 
  And D2.mapDirectionFlag = 0 
        And D2.mapErrorCode is null) 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
      /************************************************************************* 
   Notes:    -- Update code for field5 after reopen created. 
   *************************************************************************/ 
 
   Set  @varLogMsg = 'Update field5 of reopen record' 
 
    Update D 
 Set D.Field5 = convert(varchar(8),convert(datetime,LV.BeginDate),112) ,
	D.Field8 = convert(varchar(8),convert(datetime,LV.EndDate),112)
    FROM DataIOGenericFMLA D 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = @intJobID 
  AND LV.EventID = D.field2 
 WHERE D.mapJobID = @intJobID 
  AND convert( varchar,cast(LV.BeginDate as DATE) ,112) > convert(datetime,D.Field20)
 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /************************************************************************* 
   Notes: If we have sent a row for an approved leave period and there is a period set up that is denied in between another approved period, 
   do not send a new row for either the denied or approved period, unless the Leave Action/Reason combination changes for the approved leave period. #7 
   *************************************************************************/ 
 
   Set  @varLogMsg = 'Error out new approved leave if previously sent and if Action/Reason does not change' 
 
    Update D 
    Set mapErrorCode = 94, 
  Field40 = 93, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A1 
    On A1.mapJobId = D.mapJobId 
    And A1.Field2 = D.Field2 
   And A1.KeyField2 In ('LOA') 
    And A1.KeyField3 In ('ASL','PDL','CFR','MAT','PAR','FMC','FML','MCL','MIL','PER','PDP','WCF','RSL') 
    And A1.KeyField3 = D.KeyField3 
    And A1.mapRecordType = 'D' 
    And A1.mapDirectionFlag = 0 
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
    Inner Join DataIOGenericFMLA A2 
On A2.mapJobId = D.mapJobId 
    And A2.Field2 = D.Field2 
    And A2.KeyField2 In ('LOA') 
    And A2.KeyField3 In ('DEN') 
    And A2.KeyField3 = D.KeyField3 
    And A2.mapRecordType = 'D' 
    And A2.mapDirectionFlag = 0 
    And A2.mapErrorCode Is Null 
    And A2.mapActionCode In ('N','C') 
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode In ('N') 
    AND A1.KeyField2 = D.KeyField2 
    AND A1.KeyField3 = D.KeyField3 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
     Update A2 
    Set mapErrorCode = 94, 
  Field40 = 90, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A1 
    On A1.mapJobId = D.mapJobId 
    And A1.Field2 = D.Field2 
    And A1.KeyField2 In ('LOA') 
    And A1.KeyField3 In ('ASL','PDL','CFR','MAT','PAR','FMC','FML','MCL','MIL','PER','PDP','WCF','RSL') 
    And A1.KeyField3 = D.KeyField3 
And A1.mapRecordType = 'D' 
    And A1.mapDirectionFlag = 0 
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
    Inner Join DataIOGenericFMLA A2 
    On A2.mapJobId = D.mapJobId 
    And A2.Field2 = D.Field2 
    And A2.KeyField2 In ('LOA') 
    And A2.KeyField3 In ('DEN') 
    And A2.KeyField3 = D.KeyField3 
    And A2.mapRecordType = 'D' 
    And A2.mapDirectionFlag = 0 
    And A2.mapErrorCode Is Null 
    And A2.mapActionCode In ('N','C') 
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Not Null 
    And D.mapActionCode In ('N') 
    AND A1.KeyField2 = D.KeyField2 
    AND A1.KeyField3 = D.KeyField3 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
     -- INT never get picked up so the Archive will not have the scenario of Full Int Full - Query with SME. 
     -- /************************************************************************* 
     --  Notes: If there is an intermittent row that is less than 3 days that is coded in between approved full periods, do not send a new row, 
 --  unless the next full approved period after the intermittent period has a new Leave/Action Reason 
     --  Note: Compare both Full -> If > 3 = Send Else compare if reasons changed then send else don’t send. 
     --  *************************************************************************/ 
 
     --   Set  @varLogMsg = 'Error out Intermittent row if > 3 days or if in between Full files with no action/Leave reason change' 
 
     --  Update D 
     --   Set mapErrorCode = 95, 
     --Field40 = 95, 
     --Field50 = @varLogMsg 
     --  From DataIOGenericFMLA D 
     --  Inner Join ArchiveDataIOGenericFMLA A1 
     --   On A1.mapJobId = D.mapJobId 
     --   And A1.KeyField1 = D.KeyField1 
     --   And A1.KeyField2 In ('LOA') 
     --   And A1.KeyField3 In ('ASL','PDL','CFR','MAT','PAR','FMC','FML','MCL','MIL','PER','PDP','WCF','RSL') 
     --   And A1.KeyField3 = D.KeyField3 
     --   And A1.mapRecordType = 'D' 
     --   And A1.mapDirectionFlag = 0 
     --   --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
     --   --Inner Join ArchiveDataIOGenericFMLA A2 
     --   --On A2.mapJobId = D.mapJobId 
     --   --And A2.KeyField1 = D.KeyField1 
     --   --And A2.KeyField2 In ('LOA') 
     --   --And A2.KeyField3 In ('ASL','PDL','CFR','MAT','PAR','FMC','FML','MCL','MIL','PER','PDP','WCF','RSL') 
     --   --And A2.KeyField3 = D.KeyField3 
     --   --And A2.mapRecordType = 'D' 
     --   --And A2.mapDirectionFlag = 0 
     --   ----And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
     --  Where D.mapJobID = @intJobID 
     --   And D.mapRecordType = 'D' 
--   And D.mapDirectionFlag = 0 
     --   And D.mapErrorCode Is Null 
     --   And D.mapActionCode In ('N') 
     --   AND A1.KeyField3 = D.KeyField3 
     --   AND A1.Field50 = 'INT' 
     --   AND A1.mapDataChangeDate < Convert(VarChar(10),DateAdd(Day,-3,GETDATE()),101) 
 
 
 
 
 
   /************************************************************************* 
   21. For the RTW status and RTW work date fields, we will only send a Verified or Confirmed status and date (Projected will never be sent) in the following situations 
  a. If we have not sent a closure row – TRACK CHANGES 
  b. If we have not sent an Action Reason combination for a Reduced schedule row (unless it is at the same time we send the Action/Reason for a reduced schedule leave period) TRACK CHANGES 


 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
   *************************************************************************/ 
 
   -- b: 
   Set  @varLogMsg = 'we will only send a Verified or Confirmed status and date If we have not sent an Action Reason combination for a Reduced schedule row' 
 
   Update D 
    Set mapErrorCode = 95, 
  Field40 = 91, 
  Field50 = @varLogMsg 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
    And A.Field2 = D.Field2 
    And A.KeyField2 = 'LOA' 
    And A.KeyField3 = 'RSL' 
 And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode in ('N','C') 
    And D.KeyField2 In ('RFL') 
    And D.KeyField3 In ('RFL') 
 
 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
   /******************************************************************************************* 
   ***** If RFL/RFL or LOA/DEN record exists for the same event - dont send anything else on the record 
   ***** 
   *******************************************************************************************/ 
 
  -- Set  @varLogMsg = 'If multiple periods exist and 1 contains RFL/RFL or LOA/DEN combination then only send the RFL/RFL record' 
 
  -- Update D 
  --  Set mapErrorCode = 96, 
  --Field40 = 92, 
  --Field50 = @varLogMsg 
  -- From DataIOGenericFMLA D 
  -- Inner Join DataIOGenericFMLA A 
  --  On A.mapJobId = D.mapJobId 
  --  And A.Field2 = D.Field2 
  --  And A.KeyField2 in ('RFL','LOA') 
  --  And A.KeyField3 in ('RFL','DEN','PDL') 
  --  And A.mapRecordType = 'D' 
  --  And A.mapDirectionFlag = 0 
  --  AND A.mapActionCode in ('N','C') 
  --  And A.mapErrorCode is null 
 
  -- Where D.mapJobID = @intJobID 
  --  And D.mapRecordType = 'D' 
  --  And D.mapDirectionFlag = 0 
  -- And D.mapErrorCode Is Null 
  --  And D.mapActionCode in ('N','C') 
  -- And D.KeyField2 Not In ('RFL','LOA','PLA') 
  --  And D.KeyField3 Not In ('RFL','DEN','RSL') -- this field will eliminate all thats not in this list and must match KeyField3 
 
 
 
 
  -- Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
  -- Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /******************************************************************************************* 
   ***** Error out the Pregnany Related (MAT) coverage closure (DEN)if the employee 
   ***** goes into Bonding (PAR)coverage. Report the Bonfing Closure (DEN) - MAT..PAR..DEN 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'If LOA/(MAT/DEN/PAR/DEN) record exists for the same Leave event - error out MAT DEN only' 
 
Update D 
       Set mapErrorCode = 97 
 
         From DataIOGenericFMLA D 
      Inner Join DataIOGenericFMLA M 
       On M.mapJobId = D.mapJobId 
       And M.Field2 = D.Field2 
       AND M.KeyField2 in ('STD') 
       And M.KeyField3 in ('STF') 
       And D.KeyField3 in ('DEN') 
       And M.mapRecordType = 'D' 
       And M.mapDirectionFlag = 0 
-- AND M.mapActionCode in ('N','C') 
       And D.mapErrorCode is null 
       --Inner Join DataIOGenericFMLA P 
       --On P.mapJobId = D.mapJobId 
       --And P.Field1 = D.Field1 
       --AND P.KeyField2 in ('LOA') 
       --And P.KeyField3 in ('BON') 
       --And D.KeyField3 in ('DEN') 
       --And P.mapRecordType = 'D' 
    --And P.mapDirectionFlag = 0 
       --AND P.mapActionCode in ('N','C') 
       --And D.mapErrorCode is null 
 
      Where D.mapJobID = @intJobID 
       And D.mapRecordType = 'D' 
       And D.mapDirectionFlag = 0 
       And D.mapErrorCode Is Null 
       And D.mapActionCode in ('N','C') 
       And D.KeyField3 In ('DEN') 
    And D.KeyField1 = M.KeyField1 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /******************************************************************************************* 
   ***** Error out LOA DEN records that have had no previous rows sent  -- 29/07/2016 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Error out DEN rows with no previously sent rows (Approved/Appending)' 
 
Update D 
       Set mapErrorCode = 98 
  from DataIOGenericFMLA D 
  where mapJobID = @intJobID 
   AND D.KeyField3 = 'DEN' 
   AND NOT Exists (Select * 
    From ArchiveDataIOGenericFMLAHistory A 
    Where A.mapJobID = D.mapJobID 
    AND A.Field2 = D.Field2 
    AND A.KeyField3 <> 'DEN') 
 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 /******************************************************************************************* 
   ***** Error out LOA MED records that have STD/STD/STF rows sent -- 29/11/2016 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Error out MED rows with STD/STF sent rows on same file' 
 
Update D 
 SET mapErrorCode = 80 
 
 FROM DataIOGenericFMLA D 
 
 WHERE mapJobID = @intJobID 
  AND D.KeyField2 = 'LOA' 
  AND D.KeyField3 = 'MED' 
  AND Exists (SELECT * 
      FROM DataIOGenericFMLA A 
 
      WHERE A.mapJobID = D.mapJobID 
       AND A.Field2 = D.Field2 
       AND A.KeyField3 in ('STD','STF')) 
 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
   /******************************************************************************************* 
   ***** Error out RFL/RFL record if previously appeared on file and now the RTWDate and RTWDateTypeCode 
   ***** are nul or blank 
   *******************************************************************************************/ 
 
   Set  @varLogMsg = 'Error out previously approved RFL/RFL with blank CRTWDate and RTWDateTypeCode' 
 
   Update D 
    Set mapErrorCode = 89, 
  Field40 = 89, 
  Field50 = @varLogMsg 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
    And A.Field2 = D.Field2 
    And A.KeyField2 in ('RFL') 
    And A.KeyField3 in ('RFL') 
    And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
    AND A.mapActionCode in ('N','C') 
    And A.mapErrorCode is null 
    AND A.Field8 is not null 
    AND A.Field9 is not null 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode in ('C') 
    And D.KeyField2 In ('RFL') 
    And D.KeyField3 In ('RFL') 
    AND D.Field8 is null 
    AND D.Field9 is null 
 
 
 
 /******************************************************************************************* 
   ***** Update the MapActionCode to 'N' on RFL/RFL reopened rows so 
   ***** they re-appear for the closure of the adjusted reopened leave 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Reset MapAction Code to N for adjusted reopened leave' 
 
Update D 
       Set mapActionCode = 'N' 
       From DataIOGenericFMLA D 
  Inner Join DataIOGenericFMLA M 
  On M.mapJobId = D.mapJobId 
  And M.Field2 = D.Field2 
  AND D.KeyField1 = M.KeyField1 
  AND D.KeyField2 in ('RFL') 
  And D.KeyField3 in ('RFL') 
  And M.KeyField3  not in ('RFL') 
  And M.mapRecordType = 'D' 
  And M.mapDirectionFlag = 0 
  AND D.mapActionCode is Null 
        And D.mapErrorCode is null 
        AND M.mapActionCode is not Null 
        And M.mapErrorCode is null 
 
 
      Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
       And D.mapDirectionFlag = 0 
       And D.mapErrorCode Is Null 
       And D.KeyField1 = M.KeyField1 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/******************************************************************************************* 
   ***** This code is used to Produce a Full Open File of all the protections/Leaves 
   ***** that are currently open 
   *******************************************************************************************/ 
 
  -- This logic may need a registry key to enable/disable - for the moment its commented out 
  -- to allow the change file to run 
 
--      Set  @varLogMsg = 'Produce a Full Open File of all the current open protections/Leaves' 
 
-- Update D 
-- Set mapErrorCode = 999 
--  FROM DataIOGenericFMLA D 
-- INNER JOIN  DataIOFMLEvent Ev 
--  on Ev.mapJobID = D.mapJobID 
--  AND Ev.EventID = D.Field2 
-- WHERE Ev.mapJobID = @intJobID 
--  AND Ev.OpenLeaveIndicatorCode = 'C' 
 
 
--Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
--      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/***************************************************************************************** 
************** 
************** 
*****************************************************************************************/ 
 
 END 
 
 End Try 
 
 Begin Catch 
    --Get the SP Name 
    SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
    -- Store the Error Message in the var 
    SELECT @varMessage = ERROR_MESSAGE() 
 
    --This will Raise the Error with the SP Name :: Error Message Set Above 
    SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
    /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
  *************************************************************************/ 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 
 
    RAISERROR(@varMessage, 16, 1) 
 End Catch 
End 


go
dba.stagetodbo
go
