CREATE Procedure stage.sp_CustomTrackChange_G6_FML ( 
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
 
Authors : Ray Shannon 30-May-2016 
 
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
 
 Set @varStoredProc = 'sp_CustomTrackChange_G6_FML' 
 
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
    Set mapErrorCode = 90, --(98) 
  Field40 = 90, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
 
   Where D.mapJobID = @intJobID 
 And ISNULL(CAST (Field5 AS DATE),@runDate) >= @runDate 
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
    Set mapErrorCode = 91, --(90) 
  Field40 = 91, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
    And A.Field2 = D.Field2 
    And A.KeyField2 In ('LOA') 
    And A.KeyField3 != 'LAP' 
    And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99') 
 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode In ('N') 
    and d.KeyField3 = 'LAP' 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
   /************************************************************************* 
   Notes: If there is a new approved leave period that is just an extension of the existing leave, 
   AND the Action/Reason code is the same as the last row that was sent, no new row will be sent.  #5 
   *************************************************************************/ 
 
    Set  @varLogMsg = 'Error out extension on approved leave where no change in Action/Reason on Archive' 
   Update D 
   Set mapErrorCode = 92,    --(97) 
  Field40 = 92, 
  Field50 = @varLogMsg 
   From DataIOGenericFMLA D 
   Inner Join ArchiveDataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
    And A.Field2 = D.Field2 
    And A.KeyField2 = D.KeyField2 
    And A.KeyField3 = D.KeyField3 
    And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
    And D.mapErrorCode Is Null 
    And D.mapActionCode = 'N' 
    And D.KeyField2 In ('LOA') 
    And IsNull(D.Field1,'') = IsNull(A.Field1,'') 
    And IsNull(D.Field2,'') = IsNull(A.Field2,'') 
    And IsNull(D.Field3,'') = IsNull(A.Field3,'') 
    And IsNull(D.Field4,'') = IsNull(A.Field4,'') 
    And IsNull(D.Field6,'') = IsNull(A.Field6,'') 
    And IsNull(D.Field7,'') = IsNull(A.Field7,'') 
    And IsNull(D.Field8,'') = IsNull(A.Field8,'') 
    And IsNull(D.Field9,'') = IsNull(A.Field9,'') 
    AND (CAST(D.Field5 as Date) >= CAST(A.Field5 as DATE)) 
 
 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
 
      /************************************************************************* 
   Notes: If there is a new approved leave period that is just an extension of the existing leave, 
   AND the Action/Reason code is the same as the last row that was sent, no new row will be sent.  #5 
   *************************************************************************/ 
 
    Set  @varLogMsg = 'Error out extension on approved leave where no change in Action/Reason on current File' 
   Update D 
   Set mapErrorCode = 93, --(95) 
  Field40 = 93, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
   Inner Join DataIOGenericFMLA D1                                    On D1.mapJobId = D.mapJobId 
    And D1.KeyField1 != D.KeyField1 
    And D1.Field2 = D.Field2 
    And D1.KeyField2 = D.KeyField2 
    And D1.KeyField3 = D.KeyField3 
    And D1.mapRecordType = 'D' 
    And D1.mapDirectionFlag = 0 
 
   Where D.mapJobID = @intJobID 
	And D.KeyField1 != (Select MIN(D2.KeyField1)From DataIOGenericFMLA D2 
       Where D2.mapJobId = D.mapJobId 
        And D2.Field2 = D.Field2 
        And D2.KeyField2 = D.KeyField2 
        And D2.KeyField3 = D.KeyField3 
        And D2.mapRecordType = 'D' 
        And D2.mapDirectionFlag = 0) 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /************************************************************************* 
   Notes: If we have sent a row for an approved leave period and there is a period set up that is denied in between another approved period, 
   do not send a new row for either the denied or approved period, unless the Leave Action/Reason combination changes for the approved leave period. #7 
   *************************************************************************/ 
 
   Set  @varLogMsg = 'Error out new approved leave if previously sent and if Action/Reason does not change' 
 
    Update D 
    Set mapErrorCode = 94, --(93) 
  Field40 = 94, 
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
    Set mapErrorCode = 95,  --(90) 
  Field40 = 95, 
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
  c. We would send all updates/changes to the RTW statuses and dates as long as the above rows have not been sent. 
   Example, we send a Pending row, then send an approval row, 
   then there are no changes that would need a new row, but the Status is now changes to verified with a date, we would send the leave number and demographic information, 
   the effective date would equal the run date of the file on which the row is being sent and we would populate the RTW status and RTW date – the action/reason code fields would be blank 
 
 22. NOTE: For a delivering mom, there could be two separate leaves set up , the first will reflect the maternity period (6 -8 weeks dependent upon the type of delivery) and 
  a second which would be after the STD has closed and the mom continues to be out for the bonding period.  This typically will reflect 12 week FMLA between the two leaves. 
 
   *************************************************************************/ 
 
   -- b: 
   Set  @varLogMsg = 'we will only send a Verified or Confirmed status and date If we have not sent an Action Reason combination for a Reduced schedule row' 
 
   Update D 
    Set  mapErrorCode = 96, --(91) 
   Field40 = 96, 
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
 
   Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
   /******************************************************************************************* 
   ***** If RFL/RFL or LOA/DEN record exists for the same event - dont send anything else on the record 
   ***** 
   *******************************************************************************************/ 
 
   Set  @varLogMsg = 'If multiple periods exist and 1 contains RFL/RFL or LOA/DEN combination then only send the RFL/RFL record' 
 
   Update D 
    Set mapErrorCode = 97,  --(92) 
  Field40 = 97, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
   Inner Join DataIOGenericFMLA A 
    On A.mapJobId = D.mapJobId 
    And A.Field2 = D.Field2 
    And A.KeyField2 in ('RFL','LOA') 
    And A.KeyField3 in ('RFL','DEN','PDL') 
    And A.mapRecordType = 'D' 
    And A.mapDirectionFlag = 0 
    AND A.mapActionCode in ('N','C') 
    And A.mapErrorCode is null 
 
   Where D.mapJobID = @intJobID 
    And D.mapRecordType = 'D' 
    And D.mapDirectionFlag = 0 
   And D.mapErrorCode Is Null 
    And D.mapActionCode in ('N','C') 
    And D.KeyField2 Not In ('RFL','LOA','PLA') 
    And D.KeyField3 Not In ('RFL','DEN','RSL') -- this field will eliminate all thats not in this list and must match KeyField3 
 
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
  /******************************************************************************************* 
   ***** Error out the Pregnany Related (MAT) coverage closure (DEN)if the employee 
   ***** goes into Bonding (PAR)coverage. Report the Bonfing Closure (DEN) - MAT..PAR..DEN 
   *******************************************************************************************/ 
 
--      Set  @varLogMsg = 'If LOA/(MAT/DEN/PAR/DEN) record exists for the same Leave event - error out MAT DEN only' 
 
-- Update D 
--       Set mapErrorCode = 98, --(94) 
--   Field40 = 98, 
--   Field50 = @varLogMsg 
 
--         From DataIOGenericFMLA D 
--      Inner Join DataIOGenericFMLA M 
--       On M.mapJobId = D.mapJobId 
--       And M.Field2 = D.Field2 
--       AND M.KeyField2 in ('LOA') 
--       And M.KeyField3 in ('MAT') 
--       And D.KeyField3 in ('DEN') 
--       And M.mapRecordType = 'D' 
--       And M.mapDirectionFlag = 0 
----  AND M.mapActionCode in ('N','C') 
--       And D.mapErrorCode is null 
--       Inner Join DataIOGenericFMLA P 
--       On P.mapJobId = D.mapJobId 
--       And P.Field1 = D.Field1 
--       AND P.KeyField2 in ('LOA') 
--       And P.KeyField3 in ('PAR') 
--       And D.KeyField3 in ('DEN') 
--       And P.mapRecordType = 'D' 
--       And P.mapDirectionFlag = 0 
--       AND P.mapActionCode in ('N','C') 
--       And D.mapErrorCode is null 
 
--      Where D.mapJobID = @intJobID 
--       And D.mapRecordType = 'D' 
--       And D.mapDirectionFlag = 0 
--       And D.mapErrorCode Is Null 
--       And D.mapActionCode in ('N','C') 
--       And D.KeyField3 In ('DEN') 
--    And D.Field5 = P.Field5 
 
 
--      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
--      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
       Set  @varLogMsg = 'If LOA/(MAT/DEN/PAR/DEN) record exists for the same Leave event - error out MAT DEN only' 
 
 Update D 
       Set mapErrorCode = 98, --(94) 
   Field40 = 98, 
   Field50 = @varLogMsg 
 
         From DataIOGenericFMLA D 
      Inner Join DataIOGenericFMLA M 
       On M.mapJobId = D.mapJobId 
       And M.Field1 = D.Field1 
       And M.Field2 = D.Field2 
       AND M.KeyField2 in ('LOA') 
       And M.KeyField3 in ('MAT') 
       And D.KeyField3 in ('DEN') 
       And M.mapRecordType = 'D' 
       And M.mapDirectionFlag = 0 
--  AND M.mapActionCode in ('N','C') 
       And D.mapErrorCode is null 
       --Inner Join DataIOGenericFMLA P 
       --On P.mapJobId = D.mapJobId 
 
       --And P.Field1 = D.Field1 
       --AND P.KeyField2 in ('LOA') 
 
       --And P.KeyField3 in ('PAR') 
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
       AND M.KeyField3 in ('MAT') 
    --And D.Field5 = P.Field5 
 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
  /******************************************************************************************* 
   ***** Error out the PDL coverage if we have a MAT coverage for the same event. 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Error out the PDL coverage if we have a MAT coverage for the same event.' 
 
Update D 
   Set mapErrorCode = 99, -- new code 10/10/2016 
  Field40 = 99, 
  Field50 = @varLogMsg 
 
   From DataIOGenericFMLA D 
 Inner Join DataIOGenericFMLA M 
 On M.mapJobId = D.mapJobId 
    And M.Field2 = D.Field2 
    AND M.KeyField2 in ('LOA') 
    And D.KeyField3 in ('MAT') 
    And M.KeyField3 in ('PDL') 
    And M.mapRecordType = 'D' 
    And M.mapDirectionFlag = 0 
    AND M.mapActionCode in ('N','C') 
    And D.mapErrorCode is null 
 
  Where D.mapJobID = @intJobID 
   And D.mapRecordType = 'D' 
   And D.mapDirectionFlag = 0 
   And D.mapErrorCode Is Null 
   And D.mapActionCode in ('N','C') 
   And D.KeyField3 In ('MAT') 
 
 
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
  /******************************************************************************************* 
   ***** Error out LOA DEN records that have had no previous rows sent  -- 29/07/2016 
   *******************************************************************************************/ 
 
      Set  @varLogMsg = 'Error out DEN rows with no previously sent rows (Approved/Appending)' 
 
 Update D 
       SET mapErrorCode = 89, --(96) 
   Field40 = 89, 
   Field50 = @varLogMsg 
 
 FROM DataIOGenericFMLA D 
 
 WHERE mapJobID = @intJobID 
     AND D.KeyField3 = 'DEN' 
     AND NOT Exists (SELECT * 
      FROM ArchiveDataIOGenericFMLAHistory A 
      WHERE A.mapJobID = D.mapJobID 
       AND A.Field2 = D.Field2 
       AND A.KeyField3 <> 'DEN') 
 
 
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
