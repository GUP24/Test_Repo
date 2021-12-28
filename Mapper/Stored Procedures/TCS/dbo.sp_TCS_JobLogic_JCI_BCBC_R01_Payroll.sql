Create Procedure stage.sp_TCS_JobLogic_JCI_BCBC_R01_Payroll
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
Purpose : This Proc will run job-specific logic for the JCI BCBC R01  
  
Inputs  :   ClientID  
			JobID  
			TestMode  
			AuditMode  
			TrackChanges  
    
Returns :   None  
  
Authors :	Sean Macklin	21-Jan-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
	Declare @intError	int
	Declare @varMessage	varchar(255)  
	Declare @varSPName	varchar(50)  
	  
	Declare @varStoredProc	varchar(200)  
	Declare @varLogMsg		varchar(500)  
	Declare @varDWGroupID	varchar(20)  
	Declare @key			varchar(30)  
	Declare @DetailRecords	int  

	/*  
	 Declare @intClientID  int  
	 Declare @intJobID   int  
	 Declare @intJobRunLogID  int  
	 Declare @intTestMode  int  
	 Declare @intAuditMode  int  
	 Declare @intTrackChanges int  
	  
	 Set  @intClientID  = 20022  
	 Set  @intJobID    = 1474
	 Set  @intJobRunLogID  = -1  
	 Set  @intTestMode   = 1  
	 Set  @intAuditMode  = 0  
	 Set  @intTrackChanges = 0  
	*/  
	  
	  
	Set @varStoredProc = 'sp_TCS_JobLogic_JCI_BCBC_R01_Payroll'   

	/******************************************************************  
	  Get ReportFromDate and ReportToDate
	*******************************************************************/  
	   
	Set @varLogMsg = 'Get ReportFromDate and ReportToDate'   

	Declare @RunDate			DateTime
	Declare @ReportFromDate		DateTime
	Declare @ReporttoDate		DateTime
	  
	Select @RunDate = GetDate()
	Select @ReportToDate = @RunDate
	Select @ReportFromDate = @RunDate - 6

	If @@ERROR != 0
		Begin
			Set @intError = 1    
			Goto ERRORHANDLER    
		End
	 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	  
	/******************************************************************  
	  Header Record Mapping  
	*******************************************************************/  
	Set @varLogMsg = 'Header Record Mapping'   

	Select @key = convert(varchar, getdate(), 121)  
	  
	Select @key = Replace(@key, '-','')  
	Select @key = Replace(@key, ' ','')  
	Select @key = Replace(@key, ':','')  
	Select @key = Replace(@key, '.','')  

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
		Field4)
	Select Distinct
		@intJobID,															-- mapJobID  
		@intJobRunLogID,													-- mapJobRunLogID  
		0,																	-- mapDirectionFlag  
		@intSystemID,														-- mapSystemID  
		@intClientID,														-- mapClientID  
		'HD',																-- mapRecordType  
		NULL,																-- mapActionCode  
		NULL,																-- mapErrorCode  
		@key,																-- KeyField1  
		@key,																-- KeyField2  
		@key,																-- KeyField3
		'H',																-- RecordType
		Replace (Convert (Char(10),@RunDate,101),'/',''),					-- Create Date
		Replace (Convert (Char(10),@ReportFromDate,101),'/',''),			-- Reporting Begin Date
		Replace (Convert (Char(10),@ReportToDate,101),'/','')				-- Reporting End Date

	If @@ERROR != 0
		Begin
			Set @intError = 1    
			Goto ERRORHANDLER    
		End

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
		Field9,
		Field10,
		Field11,
		Field12,
		Field13,
		Field14,
		Field15,
		Field16,
		Field17,
		Field18,
		Field19)  
	Select Distinct
		@intJobID,																-- mapJobID  
		@intJobRunLogID,														-- mapJobRunLogID  
		0,																		-- mapDirectionFlag  
		@intSystemID,															-- mapSystemID  
		@intClientID,															-- mapClientID  
		'DT',																	-- mapRecordType  
		NULL,																	-- mapActionCode  
		NULL,																	-- mapErrorCode  
		CL.SubscriberID,														-- KeyField1  
		CL.ClaimID,																-- KeyField2  
		CL.BeginRowDate,														-- KeyField3
		RTrim (Me.NameLast) + ', ' + RTrim (Me.NameFirst),						-- Claimant Name
		Replace (ME.SSN,'-',''),												-- SSN 
		ME.ZIP,																	-- Zip 
		ME.GenderCode,															-- Gender 
		Convert (Char(10), ME.BirthDate,101),									-- Date of Birth 
		Convert (Char(10), CI.DisabilityBeginDate,101),							-- Disability Date 
		Convert (Char(10), CI.LastWorkDate,101),								-- Date Last Worked 
		Convert (Char(10), CL.ClaimReceiveDate,101),							-- Claim Received Date 
		Case CSM.EventCode
			When 'OP' Then 'Open'
			When 'CL' Then 'Closed'
			When 'NT' Then 'Open'
		End,																	-- Current Status 
		Convert (Char(10), Case
			When CS.ClaimStatusEffectiveDate Is Not Null 
			  and (   CS.ClaimStatusEffectiveDate < CS.ExtractDate
			       or CS.ClaimStatusTypeCode <> 'PAYINP')
			  and CS.ClaimStatusEventCode <> 'NT'
			Then CS.ClaimStatusEffectiveDate 
			When STD.UserEliminationPeriodEndDate Is Not Null Then STD.UserEliminationPeriodEndDate + 1
			When STD.PlanEliminationPeriodEndDate Is Not Null Then STD.PlanEliminationPeriodEndDate + 1
			When CL.ClaimReceiveDate Is Not Null Then CL.ClaimReceiveDate
		End,101),																-- 'Current Status Date '
		Case When	(CSM.EventCode = 'CL' And CSM.TypeCode = 'DENIAL' And CSM.ReasonCode = '181') Then
			'Not Eligible - Non-Compensable'
		Else
			CSM.Description
		End,
--		CSM.Description,														-- StatusReason
		CI.PrimaryDiagnosisCode,												-- ICD9 Code 
		Convert (Char(10), IsNull (STD.UserEliminationPeriodEndDate+1,STD.PlanEliminationPeriodEndDate+1),101),	-- Commence Date 
		Convert (Char(10), CI.DisabilityCertifyEndDate,101),					-- Approved-thru Date 
		Convert (Char(10), CI.FulltimeRTWDate,101),								-- Estimated Return to Work Date 
		CI.OccupationRelatedCode,												-- Work Related 
		Case
			When IsNull (CI.WorkLevelCode,'') = '' Then 'U'
			Else CI.WorkLevelCode
		End,																	-- Work Type 
		Convert (Char(10), CI.FulltimeRTWDate,101),								-- Date returned to work full duty 
		Convert (Char(10), CI.ParttimeRTWDate,101)								-- Date returned to work modified duty
	From DataIOClaim CL
	Inner Join DataIOMember ME
			On		ME.SubscriberID = CL.SubscriberID  
				and	ME.mapJobID = CL.mapJobID  
				and	ME.mapDirectionFlag = CL.mapDirectionFlag  
	Inner Join DataIOClaimantInfo CI  
			On		CL.SubscriberID = CI.SubscriberID  
				and	CL.ClaimID = CI.ClaimID  
				and	CL.mapJobID = CI.mapJobID  
				and	CL.mapDirectionFlag = CI.mapDirectionFlag  
	Inner Join DataIOClaimStatus CS  
			On		CL.SubscriberID = CS.SubscriberID  
				and	CL.ClaimID = CS.ClaimID  
				and	CL.mapJobID = CS.mapJobID  
				and	CL.mapDirectionFlag = CS.mapDirectionFlag  
	Left Outer Join DataIOSTDClaimCoverage STD  
			On		CL.SubscriberID = STD.SubscriberID  
				and	CL.ClaimID = STD.ClaimID  
				and	CL.mapJobID = STD.mapJobID  
				and	CL.mapDirectionFlag = STD.mapDirectionFlag  
	Left Outer Join carOCIClaimStatusMapping CSM
			On		Typecode = CS.ClaimStatusTypeCode
				And ReasonCode = CS.ClaimStatusReasonCode
	Where CL.mapJobID = @intJobID  
		And CL.mapDirectionFlag = 0  
		And IsNull (CSM.TypeCode,'') <> 'MUERR'
		And IsNull (CS.ClaimStatusReasonCode,'') <> 'WDRAWN'
		And (   CS.ClaimStatusEventCode In ('OP','NT')
			 or (	 CS.ClaimStatusEventCode = 'CL'
				 and Convert (Char(10),CS.BeginRowDate,112) >= Convert (Char(10),@ReportFromDate, 112)
				 and Convert (Char(10),CS.BeginRowDate,112) <= Convert (Char(10),@ReportToDate, 112)))
		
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

	Select @key = convert(varchar, getdate(), 121)  
	  
	Select @key = Replace(@key, '-','')  
	Select @key = Replace(@key, ' ','')  
	Select @key = Replace(@key, ':','')  
	Select @key = Replace(@key, '.','')  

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
		Field2)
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
		Cast (@DetailRecords As varchar)							-- Number of Records
--		Right ('00000000'+ Cast (@DetailRecords As varchar), 8)		-- Number of Records
	  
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
