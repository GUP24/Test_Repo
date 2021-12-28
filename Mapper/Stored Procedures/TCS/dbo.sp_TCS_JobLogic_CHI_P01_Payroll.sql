Create Procedure stage.sp_TCS_JobLogic_CHI_P01_Payroll  
      (    
       @intClientID    as int,     
       @intJobID      as int,  
       @intSystemID  as int,  
       @intJobRunLogID  as int,  
       @intTestMode    as int,    
       @intAuditMode    as int,    
       @intTrackChanges as int    
      )    
  
  
As
Begin
  
/******************************************************************  
Purpose : This Proc will run job-specific logic for the CHI P01  
  
Inputs  :   ClientID  
   JobID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Sean Macklin	06-Jan-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
Declare @intError	int
Declare @varMessage	varchar(255)  
Declare @varSPName	varchar(50)  
Declare @vcRegValue varchar(255) 
  
Declare @varStoredProc	varchar(200)  
Declare @varLogMsg		varchar(500)  
Declare @varDWGroupID	varchar(20)  
Declare @key			varchar(30)  
Declare @DetailRecords	int  
Declare @RunDate		DateTime
Declare @DataDate		DateTime
Declare @LastDataDate	Char(10)

/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
 DECLARE @intJobRunLogID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intClientID  = 22022  
 SET  @intJobID    = 1466 
 SET  @intJobRunLogID  = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
Set @varStoredProc = 'sp_TCS_JobLogic_CHI_P01_Payroll'   
Set @RunDate = GetDate()

/****************************************************************** 
Get Data Date
*******************************************************************/ 
Set @varLogMsg = 'Get Data Date' 

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'DataDate', @vcRegValue Output 

If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
Begin
	Set @DataDate = Convert (Char(10),
					Case DatePart (WeekDay, @RunDate )
						When 2 Then @RunDate  - 3
						Else  @RunDate  - 1
					End,112)
End
Else
Begin
	Set @DataDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
End

Set @vcRegValue = NULL 

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
					
/****************************************************************** 
Get Last Run Date
*******************************************************************/ 
Set @varLogMsg = 'Get Last Run Date' 

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'LastDataDate', @vcRegValue Output 

If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
Begin
	Set @LastDataDate =	Convert (Char(10),
						Case DatePart (WeekDay, @DataDate )
							When 2 Then @DataDate  - 3
							Else  @DataDate  - 1
					End,112)
End
Else
Begin
	Set @LastDataDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
End

Set @vcRegValue = NULL 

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
SELECT DISTINCT  
	@intJobID,								-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,										-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	'HD',									-- mapRecordType  
	NULL,									-- mapActionCode  
	NULL,									-- mapErrorCode  
	@key,									-- KeyField1  
	@key,									-- KeyField2  
	@key,									-- KeyField3
	'H',									-- RecordType
	'',										-- ReportNumber
	'CHI.UNUM',								-- FileName
	Convert (Char(10),@RunDate,101),		-- RunDate
	Convert (Char(10),@DataDate,101),		-- ReportFromDate
	Convert (Char(10),@DataDate,101)		-- ReportThroughDate


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/****************************************************************** 
Set Run Date and Data Date for next run
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date and Data Date for next run' 

Update mapJobsRegistry
	Set Value = Convert (Char(8),@DataDate,112)
Where	mapJobsId = @intJobId
	And	KeyValue = 'LastDataDate'

Update mapJobsRegistry
	Set Value = Convert (Char(8),@RunDate,112)
Where	mapJobsId = @intJobId
	And	KeyValue = 'DataDate'

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
	
/******************************************************************  
  Detail Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Detail Record Mapping'   
  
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
	Field18,
	Field19,
	Field20,
	Field21,
	Field22,
	Field23,
	Field24)  
Select Distinct
	@intJobID,										-- mapJobID  
	@intJobRunLogID,								-- mapJobRunLogID  
	0,												-- mapDirectionFlag  
	@intSystemID,									-- mapSystemID  
	@intClientID,									-- mapClientID  
	'DT',											-- mapRecordType  
	NULL,											-- mapActionCode  
	NULL,											-- mapErrorCode  
	CL.SubscriberID,								-- KeyField1  
	CL.ClaimID,										-- KeyField2  
	CL.BeginRowDate,								-- KeyField3
	'2',											-- RecordType
	Convert (Char(10),@RunDate,101),				-- ReportDate
	CL.ClaimId,										-- ClaimNumber
	Case
		When Len (ICI.EmployeeId) > 11 Then Null
		Else ICI.EmployeeId
	End,											-- EEID
	Me.NameLast,									-- EmployeeLastName
	Me.NameFirst,									-- EmployeeFirstName
	Left (Me.NameMiddle,1),							-- EmployeeMiddleInitial
	Case
		When Left (CI.PrimaryDiagnosisCode,3) >= '630'
			and Left (CI.PrimaryDiagnosisCode,3) <= '676' Then '303'
		Else '301'
	End,											-- LeaveReason
	Case CS.ClaimStatusReasonCode
		When 'Recur' Then 'Y'
		Else 'N'
	End,											-- RelatedAbsence/Re- OpenIndicator
	Case 
		When CSM.EventCode = 'NT' And TypeCode = 'Erspnd' Then 'CL'
		When CSM.EventCode = 'NT' And TypeCode <> 'Erspnd' Then 'OP'
		Else CSM.EventCode
	End,											-- CurrentClaimStatus
	Convert (Char, CI.ParttimeRTWDate,101),			-- LeaveDateChanged
	Convert (Char, CI.LastWorkDate,101),			-- Last Day Worked   
	Convert (Char, CI.DisabilityBeginDate,101),		-- DateofDisability
	Convert (Char, CI.DisabilityCertifyEndDate,101),	-- ExpectedReturntoWorkdate
	Convert (Char, CI.ActualMaternityDeliveryDate,101),		-- ActualDateofBirth
	Case
		When (STD.UserEliminationPeriodEndDate) Is Not Null Then Convert (Char, DateAdd (day, 1, STD.UserEliminationPeriodEndDate), 101)
		When (STD.PlanEliminationPeriodEndDate) Is Not Null Then Convert (Char, DateAdd (day, 1, STD.PlanEliminationPeriodEndDate), 101)
	End,													-- DateBenefitsBegin
	Convert (Char, CI.DisabilityCertifyEndDate,101),		-- DateBenefitsEnd
	Case When	(CSM.EventCode = 'CL' And CSM.TypeCode = 'DENIAL' And CSM.ReasonCode = '181') Then
		'Not Eligible - Non-Compensable'
	Else
		CSM.Description
	End,	
--	CSM.Description,										-- StatusReason
	bIN.LastName,											-- CaseManagersLastName
	bIN.FirstName,											-- CaseManagerFirstName
	Case CP.ComponentCode
		When 'NPP' Then Convert (Char, CP.BeginDate, 101)
	End,													-- NonPayablePeriodBegin
	Case CP.ComponentCode
		When 'NPP' Then Convert (Char, CP.EndDate, 101)
	End														-- NonPayablePeriodEnd
From DataIOClaim CL
Inner Join DataIOClaimStatus CS  
	On		CL.SubscriberID = CS.SubscriberID  
		and	CL.ClaimID = CS.ClaimID  
		and	CL.mapJobID = CS.mapJobID  
		and	CL.mapDirectionFlag = CS.mapDirectionFlag  
Inner Join DataIOMember ME
	On		CL.SubscriberID = ME.SubscriberID  
		and	CL.mapJobID = ME.mapJobID  
		and	CL.mapDirectionFlag = ME.mapDirectionFlag  
Inner Join DataIOClaimantInfo CI  
	On		CL.SubscriberID = CI.SubscriberID  
		and	CL.ClaimID = CI.ClaimID  
		and	CL.mapJobID = CI.mapJobID  
		and	CL.mapDirectionFlag = CI.mapDirectionFlag  
Left Outer Join DataIOSTDClaimCoverage STD  
	On		CL.SubscriberID = STD.SubscriberID  
		and	CL.ClaimID = STD.ClaimID  
		and	CL.mapJobID = STD.mapJobID  
		and	CL.mapDirectionFlag = STD.mapDirectionFlag  
Inner Join DataIOInsuredClaimInfo ICI
	On		CL.SubscriberID = ICI.SubscriberID  
		and	CL.ClaimID = ICI.ClaimID  
		and	CL.mapJobID = ICI.mapJobID  
		and	CL.mapDirectionFlag = ICI.mapDirectionFlag  
Left Outer Join DataIOComponentPayee CP
	On		CL.SubscriberID = CP.SubscriberID  
		and	CL.ClaimID = CP.ClaimID  
		and	CL.mapJobID = CP.mapJobID  
		and	CL.mapDirectionFlag = CP.mapDirectionFlag  
		and CP.ComponentCode = 'NPP'
Inner Join carOCIClaimStatusMapping CSM
	On		CSM.Typecode = CS.ClaimStatusTypeCode
		And CSM.ReasonCode = CS.ClaimStatusReasonCode
Inner Join basUser bU
	On		bU.mapClientID = @intClientID
		And bU.mapJobID    = CL.mapJobId
		And bU.UserID      = CL.UserId
Inner Join basIndividualName bIN
	On		bIN.mapJobId = bU.mapJobId
		And BIN.CustomerId = bU.CustomerId
Where CL.mapJobID = @intJobID  
	And CL.mapDirectionFlag = 0  
	And (   (     CSM.EventCode  In ('OP','NT')
			 And (   Convert (Char(10),IsNull (CI.DisabilityBeginDate,CI.LastWorkDate),112) <= Convert (Char(10),@RunDate + 35,112)
			      or Convert (Char(10),CI.LastWorkDate,112) <= Convert (Char(10),@RunDate,112)))
	     or (     CSM.EventCode  = 'CL'
			 And  Convert (Char(10),CS.BeginRowDate,112) > @LastDataDate))

If @@Error != 0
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
Where	mapJobID = @intJobID  
	and	mapJobRunLogID = @intJobRunLogID  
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
	@intJobID,													-- mapJobID  
	@intJobRunLogID,											-- mapJobRunLogID  
	0,															-- mapDirectionFlag  
	@intSystemID,												-- mapSystemID  
	@intClientID,												-- mapClientID  
	'TR',														-- mapRecordType  
	NULL,														-- mapActionCode  
	NULL,														-- mapErrorCode  
	@key,														-- KeyField1  
	@key,														-- KeyField2  
	@key,														-- KeyField3
	'T',														-- RecordType
	'',															-- ReportNumber
	Cast (@DetailRecords As varchar)							-- Number of Records
  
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

	RaisError(@varMessage, 16, 1)  
  
	Return
End

go
dba.stagetodbo
go
