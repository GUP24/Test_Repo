create procedure stage.sp_JobLogic_FCUSD_Claim_Status_232  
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
Purpose : This Proc will run job-specific logic for the M&T Bank
  
Inputs  :   ClientID  
			JobID  
			TestMode  
			AuditMode  
			TrackChanges  
    
Returns :   None  
  
Authors :	Larry Huse 10/12/17 - TASK0192560
  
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
	Declare @LastDataDate Char(10)
	declare @RestoreArchiveID int

	/*  
	 Declare @intClientID  int  
	 Declare @intJobID   int  
	 Declare @intJobRunLogID  int  
	 Declare @intTestMode  int  
	 Declare @intAuditMode  int  
	 Declare @intTrackChanges int  
	  
	 Set  @intClientID  = 22028
	 Set  @intJobID    = 1473 
	 Set  @intJobRunLogID  = -1  
	 Set  @intTestMode   = 1  
	 Set  @intAuditMode  = 0  
	 Set  @intTrackChanges = 0  
	*/  

	Set @varStoredProc = object_name(@@procid)


	Set @varLogMsg = 'Get Job Run Date' 

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output 

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
	Begin
		Set @RunDate =	GETDATE()
	End
	Else
	Begin
		Set @RunDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
	End

	Set @vcRegValue = NULL 

	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


	/****************************************************************** 
	Get RestoreArchiveID
	*******************************************************************/ 
	Set @varLogMsg = 'Get RestoreArchiveID' 

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @vcRegValue Output 

	If (@vcRegValue IS NULL OR isnumeric(@vcRegValue) = 0) 
	Begin
		Set @RestoreArchiveID = -1
	End
	Else
	Begin
		Set @RestoreArchiveID = CONVERT(int, @vcRegValue)
	End

	Set @vcRegValue = NULL 

	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

	
	/****************************************************************** 
	Get Data Date
	*******************************************************************/ 
	Set @varLogMsg = 'Get Data Date' 

	Set @DataDate = Convert (Char(10),
					Case DatePart (WeekDay, @RunDate )
						When 2 Then @RunDate  - 3
						Else  @RunDate  - 1
					End,112)


	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
						
	/****************************************************************** 
	Get Last Run Date
	*******************************************************************/ 
	Set @varLogMsg = 'Get Last Data Date' 

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'LastDataDate', @vcRegValue Output 

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0 or @RestoreArchiveID = -1) -- If RestoreArchive = -1 then reset last data date
	Begin
		Set @LastDataDate =	'1/1/2000'
	End
	Else
	Begin
		Set @LastDataDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
	End

	Set @vcRegValue = NULL 

	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


	/****************************************************************** 
	Set Run Date and Data Date for next run
	*******************************************************************/ 
	Set @varLogMsg = 'Set Last Data Date and Data Date for next run' 

	Update mapJobsRegistry
		Set Value = Convert (Char(8),@DataDate,112)
	Where	mapJobsId = @intJobId
		And	KeyValue = 'LastDataDate'

	Update mapJobsRegistry
		Set Value = Convert (Char(8),@DataDate,112)
	Where	mapJobsId = @intJobId
		And	KeyValue = 'DataDate'

	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

	/******************************************************************  
	  Detail Record Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'Detail Record Mapping'   
  
	create table #DetailRecords
	(
		RecordType					varchar(255),
		SubscriberID				varchar(255),
		ClaimID						varchar(255),
		ClaimantName				varchar(255),
		ClaimNumber					varchar(255),
		EEState						varchar(255),
		WrkRelInd					varchar(255),
		NewClmInd					varchar(255),
		ClaimStatus					varchar(255),
		StatusEffectiveDate			varchar(255),
		DateOfDisability			varchar(255),
		BenefitEffectiveDate		varchar(255),
		AuthorizedEndDate			varchar(255),
		BenefitEndDate				varchar(255),
		PhysicianStatementInd		varchar(255),
		EmployeeStatementInd		varchar(255),
		EmployerStatementInd		varchar(255),
		ASMIndicator				varchar(255)

	)


	insert into #DetailRecords
		Select Distinct
		'DTL',												-- RecordType  
		CL.SubscriberID,									-- SubscriberID
		CL.ClaimID,											-- ClaimID  
		rtrim(ME.NameLast) + ', ' 
			+ rtrim(ME.NameFirst) ,							-- ClaimantName
		CD.NavilinkClaimID ,								-- Claim Number
		'CA',												-- Work State
		CI.OccupationRelatedCode ,							-- WrkRelInd
		case
			when CL.ClaimReceiveDate >= dateadd(dd,-7,@RunDate)
				then convert(varchar(2),left(datename(dw,CL.ClaimReceiveDate),2))
		end,												-- NewClmInd
		carOCI.OCIStatusReason,								-- Claim Status 
		convert(varchar(10),CS.ClaimStatusEffectiveDate
			,101),											-- Claim Status Effective Date
		convert(varchar(10),CI.DisabilityBeginDate,101),	-- DisabilityDate 
		convert(varchar(10),CP.PaymentPeriodBeginDate
			,101),											-- Benefit Effective Date 
		convert(varchar(10),
			CI.DisabilityCertifyEndDate,101),				-- Authorized End date 
		convert(varchar(10),
			CI.DisabilityCertifyEndDate,101),				-- Benefit End date 
		CL.MedicalInformationReceiveCode,					-- Physician Statement Indicator
		CL.EmployeeFormReceiveCode,							-- Employee Statement Indicator
		CL.EmployerFormReceiveCode,							-- Employer Statement Indicator
		case
			when CD.PrimaryDiagnosisCode like 's%'
				or CD.PrimaryDiagnosisCode like 't%'
					then 'A'
			when CD.PrimaryDiagnosisCode like 'o%'
				or CD.PrimaryDiagnosisCode like 'p%'
					then 'M'
			else
				'S'
		end													-- ASM Indicator

	From DataIOClaim_232 CL
	inner join DataIOClaimPayment_232 CP
		on CL.ClaimID = CP.ClaimID
			and CL.mapJobID = CP.mapJobID
			and CL.SubscriberID = CP.SubscriberID
	Inner Join DataIOClaimStatus_232 CS  
		On		CL.SubscriberID = CS.SubscriberID  
			and	CL.ClaimID = CS.ClaimID  
			and	CL.mapJobID = CS.mapJobID  
			and	CL.mapDirectionFlag = CS.mapDirectionFlag  
	INNER JOIN carOCIbasClaimStatusMapping carOCI 
		ON	CS.ClaimStatusEventCode= carOCI.BASEventCode 
			AND CS.ClaimStatusReasonCode = carOCI.BASReasonCode 
			AND CS.ClaimStatusTypeCode= carOCI.BASTypeCode
	Inner Join DataIOIndividualAgreement_232 IA
		On		CL.SubscriberID = IA.SubscriberID  
			and	CL.ClaimID = IA.ClaimID  
			and	CL.mapJobID = IA.mapJobID  
			and	CL.mapDirectionFlag = IA.mapDirectionFlag  
	Inner Join DataIOIndividualPlan_232 IP
		On IP.ClaimID = CL.ClaimID  
		And IP.mapJobID = CL.mapJobID
	Inner Join DataIOMember_232 ME
		On		CL.SubscriberID = ME.SubscriberID  
			and	CL.mapJobID = ME.mapJobID  
			and	CL.mapDirectionFlag = ME.mapDirectionFlag  
	Inner Join DataIOClaimantInfo_232 CI  
		On		CL.SubscriberID = CI.SubscriberID  
			and	CL.ClaimID = CI.ClaimID  
			and	CL.mapJobID = CI.mapJobID  
			and	CL.mapDirectionFlag = CI.mapDirectionFlag  
	Left Outer Join DataIOSTDClaimCoverage_232 STD  
		On		CL.SubscriberID = STD.SubscriberID  
			and	CL.ClaimID = STD.ClaimID  
			and	CL.mapJobID = STD.mapJobID  
			and	CL.mapDirectionFlag = STD.mapDirectionFlag  
	Left Outer Join DataIOInsuredClaimInfo_232 ICI
		On		CL.SubscriberID = ICI.SubscriberID  
			and	CL.ClaimID = ICI.ClaimID  
			and	CL.mapJobID = ICI.mapJobID  
			and	CL.mapDirectionFlag = ICI.mapDirectionFlag  
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
	Inner Join basUser_232 bU
		On		bU.mapClientID = @intClientID
			And bU.mapJobID    = CL.mapJobId
			And bU.UserID      = CL.UserId
	inner join DataIOClaimDiagnosis_232 CD
	   on CL.ClaimID = CD.SourceClaimID
	   and CD.PrimaryDiagnosisTypeID = 10743 -- ICD 10
	   and CL.mapJobID = CD.mapJobID
	Inner Join basIndividualName_232 bIN
		On		bIN.mapJobId = bU.mapJobId
			And BIN.CustomerId = bU.CustomerId
	Where CL.mapJobID = @intJobID  
		--And CL.mapDirectionFlag = 0  
		And IsNull (CSM.TypeCode,'') <> 'MUERR'
		And CSM.EventCode In ('OP','NT','CL')
		and CI.DisabilityBeginDate <= @RunDate

	--Where CL.mapJobID = @intJobID  
	--	And CL.mapDirectionFlag = 0  
	--	And IsNull (CSM.TypeCode,'') <> 'MUERR'
	--	And (   CSM.EventCode In ('OP','NT')
	--		 or (     CSM.EventCode   = 'CL'
	--			 And  Convert (Char(10),CS.BeginRowDate,112) > convert(datetime,@LastDataDate)))


	Insert Into DataIOGeneric_232 (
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
		Field15)
	Select Distinct
		@intJobID,											-- mapJobID  
		@intJobRunLogID,									-- mapJobRunLogID  
		0,													-- mapDirectionFlag  
		@intSystemID,										-- mapSystemID  
		@intClientID,										-- mapClientID  
		RecordType,											-- mapRecordType  
		NULL,												-- mapActionCode  
		NULL,												-- mapErrorCode  
		SubscriberID,										-- KeyField1  
		ClaimID,											-- KeyField2  
		BenefitEffectiveDate,								-- KeyField3
		ClaimantName,										-- ClaimantName
		ClaimNumber ,										-- Claim Number
		EEState ,											
		WrkRelInd ,											
		NewClmInd,										
		ClaimStatus,
		StatusEffectiveDate,
		DateOfDisability,
		BenefitEffectiveDate,
		AuthorizedEndDate,
		BenefitEndDate,
		PhysicianStatementInd,
		EmployeeStatementInd,
		EmployerStatementInd,
		ASMIndicator

	from #DetailRecords


	Return
  
ErrorHandler:  
	--Get the SP name  
	Select @varSPName = object_name(@@procid)  
  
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
