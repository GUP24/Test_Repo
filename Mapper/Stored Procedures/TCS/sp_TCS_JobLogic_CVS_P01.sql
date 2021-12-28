Create Procedure stage.sp_TCS_JobLogic_CVS_P01
      (
       @intClientID    as int,
       @intJobID      as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the CVS P01

Inputs  :   ClientID
   JobID
   TestMode
   AuditMode
   TrackChanges

Returns :   None

Authors : Jeremy Gannaway   10/24/2011

History:

04/16/2012 Modified to exclude closed claims if they were reported previously. Always show open claims (QC# 159476)

	Jeremy Gannaway		08/24/2012		QC# 165132
		-Optimized detail record mapping query
		
	Jeremy Gannaway		10/16/2013
		-Modified a couple of joins to take advantage of indexes
	
	Jay Buckley 		04/16/2015		QC#202336
		- modified to add product 0031 for policy 00299889

			Larry Huse 10/8/15 - QC # 204561 - Change logic for Leave Reason

Notes:

*******************************************************************/

 Declare @intError int
 Declare @varMessage varchar(255)
 Declare @varSPName varchar(50)

 DECLARE @vcRegValue   varchar(255)
 Declare @varStoredProc  varchar(200)
 Declare @varLogMsg   varchar(500)
 Declare @varDWGroupID  varchar(20)
 Declare @key    varchar(30)
 Declare @DetailRecords  int
 Declare @RunDate   DateTime
 Declare @DataDate   DateTime
 Declare @intArchiveLogID int
 /*
  Declare @intClientID  int
  Declare @intJobID   int
  Declare @intJobRunLogID  int
  Declare @intTestMode  int
  Declare @intAuditMode  int
  Declare @intTrackChanges int

  Set  @intClientID  = 22038
  Set  @intJobID    = 1713
  Set  @intJobRunLogID  = -1
  Set  @intTestMode   = 1
  Set  @intAuditMode  = 0
  Set  @intTrackChanges = 0
 */

 Set @varStoredProc = 'sp_TCS_JobLogic_CVS_P01'

 /******************************************************************
   Get RestoreArchiveFromLoadLogID
 *******************************************************************/
 Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

 Exec sp_mapGetDBRegValue @intClientID,
        @intJobID,
        'RestoreArchiveFromLoadLogID',
        @vcRegValue Output

 If (@vcRegValue Is Null Or IsNumeric(@vcRegValue) = 0)
  Set @intArchiveLogID = -1
 Else
  Set @intArchiveLogID = Convert(Int, @vcRegValue)

 Set @vcRegValue = Null

 If @@ERROR != 0
  Begin
   Set @intError = 1
   Goto ERRORHANDLER
  End

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 /******************************************************************
   Get Run Date
 *******************************************************************/
 Set @varLogMsg = 'Get Run Date'

 Exec sp_mapGetDBRegValue @intClientID,
        @intJobID,
        'JobRunDate',
        @vcRegValue Output

 If (@vcRegValue Is Null Or IsDate(@vcRegValue) = 0)
  Set @RunDate = GetDate()
 Else
  Set @RunDate = Convert(Datetime, @vcRegValue)

 Set @DataDate = Convert (Char(10),
     Case DatePart (WeekDay, @RunDate )
      When 2 Then @RunDate  - 3
      Else  @RunDate  - 1
     End,112)

 Set @vcRegValue = null

 If @@ERROR != 0
  Begin
   Set @intError = 1
   Goto ERRORHANDLER
  End

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 /******************************************************************
   Header Record Mapping
 *******************************************************************/

 Set @varLogMsg = 'Header Record Mapping'

 Select @key = 'H'

 Insert Into DataIOGeneric (
  mapJobID,
  mapJobRunLogID,
  mapDirectionFlag,
  mapSystemID,
  mapClientID,
  mapRecordType,
  mapActionCode,
  mapErrorCode,
  KeyField1,
  KeyField2,
  KeyField3,
  Field1,
  Field2,
  Field4,
  Field5,
  Field6,
  Field7)
 Select Distinct
  @intJobID,        -- mapJobID
  @intJobRunLogID,      -- mapJobRunLogID
  0,          -- mapDirectionFlag
  @intSystemID,       -- mapSystemID
  @intClientID,       -- mapClientID
  'HD',         -- mapRecordType
  NULL,         -- mapActionCode
  NULL,         -- mapErrorCode
  @key,         -- KeyField1
  @key,         -- KeyField2
  @key,         -- KeyField3
  'H',         -- RecordType
  '',          -- ReportNumber
  'ES7538B1',        -- FileName
  Convert (Char(10),@RunDate,101),  -- RunDate
  Convert (Char(10),@DataDate,101),  -- ReportFromDate
  Convert (Char(10),@DataDate,101)   -- ReportThroughDate

 If @@ERROR != 0
  Begin
   Set @intError = 1
   Goto ERRORHANDLER
  End

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 /******************************************************************
   Get records where claims were closed and on the last file sent
 *******************************************************************/
 Set @varLogMsg = 'Get records where claims were closed and on the last file sent'

 SELECT KeyField2, Field11 INTO #tmp
 FROM (	SELECT KeyField2, Field11, RANK() OVER (PARTITION BY KeyField2 ORDER BY mapArchiveBeginLogID DESC) as R
		FROM ArchiveDataIOGenericHistory
		WHERE mapJobID = @intJobID
			AND mapRecordType = 'DT' ) x
 WHERE R = 1
	AND Field11 = 'CL'
 OPTION (OPTIMIZE FOR(@intJobID = 1713))

 CREATE NONCLUSTERED INDEX IDX_tmp ON #tmp (KeyField2, Field11)

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 /******************************************************************
   Detail Record Mapping
 *******************************************************************/

 Set @varLogMsg = 'Detail Record Mapping'

 Insert Into DataIOGeneric (
  mapJobID,
  mapJobRunLogID,
  mapDirectionFlag,
  mapSystemID,
  mapClientID,
  mapRecordType,
  mapActionCode,
  mapErrorCode,
  KeyField1,
  KeyField2,
  KeyField3,
  Field1,
  Field2,
  Field3,
  Field4,
  Field5,
  Field6,
  Field7,
  Field8,
  Field10,
  Field11,
  Field12,
  Field13,
  Field14,
  Field15,
  Field17,
  Field19,
  Field20,
  Field21,
  Field22,
  Field25)
 Select Distinct
  @intJobID,           -- mapJobID
  @intJobRunLogID,         -- mapJobRunLogID
  0,             -- mapDirectionFlag
  @intSystemID,          -- mapSystemID
  @intClientID,          -- mapClientID
  'DT',            -- mapRecordType
  NULL,            -- mapActionCode
  NULL,            -- mapErrorCode
  ME.MemberID,         -- KeyField1
  CL.ClaimID,           -- KeyField2
  CL.ClaimID,           -- KeyField3
  '2',            -- RecordType
  Convert (Char(10),@RunDate,101),     -- ReportDate
  CL.ClaimId,           -- ClaimNumber
  LTrim (ICI.EmployeeId),        -- EEID
  Me.NameLast,          -- EmployeeLastName
  Me.NameFirst,          -- EmployeeFirstName
  Left (Me.NameMiddle,1),        -- EmployeeMiddleInitial
  Case
   When CD.PrimaryDiagnosisCode in ('650','646.90','646.9','669.70','669.7','669.71','080','026.9','082')
	  OR CD.SecondaryDiagnosisCode IN ('650','646.90','646.9','669.70','669.7','669.71','080','026.9','082')
    Then '303'
/*   When Left (CI.PrimaryDiagnosisCode,3) >= '630'			*/
/*    and Left (CI.PrimaryDiagnosisCode,3) <= '676' Then '30*/
   Else '301'
  End,            -- LeaveReason
  Case CS.ClaimStatusReasonCode
   When 'Recur' Then 'Y'
   Else 'N'
  End,            -- RelatedAbsence/Re- OpenIndicator
  Case
   When M.OCICurrentStatus = 'Open' Then 'OP'
   When M.OCICurrentStatus = 'Closed' Then 'CL'
  End,            -- CurrentClaimStatus
  Convert (Char, CI.ParttimeRTWDate,101),    -- LeaveDateChanged
  Convert (Char, CI.LastWorkDate,101),    -- Last Day Worked
  Convert (Char, CI.DisabilityBeginDate,101),   -- DateofDisability
  Convert (Char, IsNull (CI.DisabilityCertifyEndDate,CI.ClaimResolutionExpectedDate),101), -- ExpectedReturntoWorkdate
  Convert (Char, CI.ActualMaternityDeliveryDate,101), -- ActualDateofBirth
  Convert (Char, IsNull (CI.DisabilityCertifyEndDate,CI.ClaimResolutionExpectedDate),101), -- ExpectedReturntoWorkdate
  M.OCIStatusReason,         -- StatusReason
  bIN.LastName,          -- CaseManagersLastName
  bIN.FirstName,          -- CaseManagerFirstName
  Case IA.PolicyID
   When '00135037' Then '0469'
   When '00135036' Then '0008'
   When '00135035' Then '0045'
   When '00135038' Then '0038'
   When '00141772' Then '0038'
   ---Jay Buckley 04-16-2015 QC #202336
   When '00299889' Then '0031'		--- End JB 04-16-2015
   When '00881236' Then '0469'
  End              -- Product
 From DataIOClaim CL
 Inner Join DataIOClaimStatus CS
  On CL.ClaimID = CS.ClaimID
  and CL.mapJobID = CS.mapJobID
 Inner Join DataIOIndividualAgreement IA
  On CL.ClaimID = IA.ClaimID
  and CL.mapJobID = IA.mapJobID
 Inner Join DataIOMember ME
  On CL.MemberID = ME.MemberID
  and CL.mapJobID = ME.mapJobID
 Inner Join DataIOClaimantInfo CI
  On CL.ClaimID = CI.ClaimID
  and CL.mapJobID = CI.mapJobID
 Left Outer Join DataIOInsuredClaimInfo ICI
  On CL.ClaimID = ICI.ClaimID
  and CL.mapJobID = ICI.mapJobID
 Inner Join carOCIBASClaimStatusMapping M
  On M.BASEventCode = CS.ClaimStatusEventCode
  And M.BASTypeCode = CS.ClaimStatusTypeCode
  And M.BASReasonCode = CS.ClaimStatusReasonCode
 Inner Join basUser bU
  On bU.mapJobID = CL.mapJobId
  And bU.UserID = CL.UserId
 Inner Join basIndividualName bIN
  On bIN.mapJobId = bU.mapJobId
  And BIN.CustomerId = bU.CustomerId
 inner join DataIOClaimDiagnosis CD
	on CL.ClaimID = CD.SourceClaimID
	and CL.mapJobID = CD.mapJobID
Left Join #tmp t
  On t.KeyField2 = CL.ClaimID
 Where CL.mapJobID = @intJobID
  And CL.AdminAreaCode <> 'LIF'
  And M.OCIStatusReason <> 'Marked Up In Error'
  And	(M.OCICurrentStatus='Open'
			OR
		(M.OCICurrentStatus='Closed' AND t.Field11 is null))
	And Not (IA.PolicyId = '00881236'
	And		 IA.DivisionId Not In ('0700','0701','0702','0703','0704','0705'))
 
 DROP TABLE #tmp
 
 Update DO
  Set Field18 = (Select Convert (Char, Min (CP.BeginDate), 101)
      From DataIOComponentPayee CP
      Where DO.KeyField2 = CP.ClaimID
       --And DO.KeyField1 = CP.SubscriberID
       And DO.mapJobID = CP.mapJobID
       And CP.ComponentCode In ('BB','PBB','RBB')) -- DateBenefitsBegin
 From DataIOGeneric DO
 Where DO.mapJobId = @intJobId
  And DO.mapRecordType = 'DT'

 Update DO
  Set Field23 = (Select Convert (Char, Min (CPD.BeginDate), 101)
      From DataIOClaimPaymentDetail CPD
      Where DO.KeyField2 = CPD.ClaimID
       --And DO.KeyField1 = CPD.SubscriberID
       And DO.mapJobID = CPD.mapJobID
       And CPD.ComponentCode In ('NPP'))    -- NonPayablePeriodBegin
 From DataIOGeneric DO
 Where DO.mapJobId = @intJobId
  And DO.mapRecordType = 'DT'

 Update DO
  Set Field24 = (Select Convert (Char, Max (CPD.EndDate), 101)
      From DataIOClaimPaymentDetail CPD
      Where DO.KeyField2 = CPD.ClaimID
       --And DO.KeyField1 = CPD.SubscriberID
       And DO.mapJobID = CPD.mapJobID
       And CPD.ComponentCode In ('NPP'))    -- NonPayablePeriodEnd
 From DataIOGeneric DO
 Where DO.mapJobId = @intJobId
  And DO.mapRecordType = 'DT'

 If @@ERROR != 0
  Begin
   Set @intError = 1
   Goto ERRORHANDLER
  End

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 /******************************************************************
   Trailer Record Mapping
 *******************************************************************/
 Set @varLogMsg = 'Trailer Record Mapping'

 Select @key = 'T'

 Select @DetailRecords = Count(*)
 From DataIOGeneric
 Where mapJobID = @intJobID
  and mapJobRunLogID = @intJobRunLogID
  and mapRecordType = 'DT'

 Insert Into DataIOGeneric (
  mapJobID,
  mapJobRunLogID,
  mapDirectionFlag,
  mapSystemID,
  mapClientID,
  mapRecordType,
  mapActionCode,
  mapErrorCode,
  KeyField1,
  KeyField2,
  KeyField3,
  Field1,
  Field2,
  Field3)
 Select Distinct
  @intJobID,             -- mapJobID
  @intJobRunLogID,           -- mapJobRunLogID
  0,               -- mapDirectionFlag
  @intSystemID,            -- mapSystemID
  @intClientID,            -- mapClientID
  'TR',              -- mapRecordType
  NULL,              -- mapActionCode
  NULL,              -- mapErrorCode
  @key,              -- KeyField1
  @key,              -- KeyField2
  @key,              -- KeyField3
  'T',              -- RecordType
  '',               -- ReportNumber
  Right ('          '+ Cast (@DetailRecords As varchar), 10) -- Number of Records

 If @@ERROR != 0
  Begin
   Set @intError = 1
   Goto ERRORHANDLER
  End

 Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 Return

ErrorHandler:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 Select @varMessage = Case @intError
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
       Else 'General Error at ' + Cast(@intError as varchar)
      End

 --This will Raise the Error with the SP Name :: Error Message Set Above
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

 /*************************************************************************
 Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


 RaisError (@varMessage, 16, 1)

 Return
End


go
dba.stagetodbo
go
