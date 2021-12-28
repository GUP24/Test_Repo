create Procedure stage.sp_JobLogic_MAndT_Bank_Payroll  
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
  
Authors :	Larry Huse 10/19/15
  
History:   
		 lsh 5/19/16 - QC #205819 - Added logic to reassign to STD if Approved Through Date > ParentalLeaveDate 

		lsh 8/22/16 - QC #206446 - Added additional parental leave ICD codes.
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
	  STD Header Record Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'STD Header Record Mapping'   

	Select @key = 'STDH' 
 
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
		Field19,
		Field22,
		Field23,
		Field51)
	Select Distinct
		@intJobID,								-- mapJobID  
		@intJobRunLogID,						-- mapJobRunLogID  
		0,										-- mapDirectionFlag  
		@intSystemID,							-- mapSystemID  
		@intClientID,							-- mapClientID  
		'STDHD',								-- mapRecordType  
		NULL,									-- mapActionCode  
		NULL,									-- mapErrorCode  
		@key,									-- KeyField1  
		@key,									-- KeyField2  
		@key,									-- KeyField3
		'Claimant Name'	,						-- Claimant Name
		'Claim Number' ,						-- Claim Number
		'SSN',									-- SSN
		'Division',								-- Division
		'Status Reason',						-- Status Reason
		'Eligibility Group',					-- Eligibility Group
		'Choice',								-- Choice
		'Disability Date',						-- Disability Date
		'Benefit Begin Date',					-- Benefit Begin Date
		'Approved-Thru Date',					-- Approved Thru Date
		'Full Time RTW Date',					-- Full Time RTW Date
		'Work Related',							-- Work Related
		'Work Type',							-- Work Type
		'Current Status',						-- Current Status
		'Date of Birth',						-- Date of Birth
		'Date Last Worked',						-- Date Last Worked
		'Claim Received Date',					-- Claim Received Date
		'Zip',									-- Zip
		'Run Date',								-- Run Date
		'Claim Status Type Code',				-- Claim Status Type Code
		'Claim Status Effective Date',			-- Claim Status Effective Date
		'Claim Closed Date'						-- Claim Closed Date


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
	  STD Detail Record Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'STD Detail Record Mapping'   
  
	create table #DetailRecords
	(
		RecordType					varchar(255),
		SubscriberID				varchar(255),
		ClaimID						varchar(255),
		ClaimantName				varchar(255),
		ClaimNumber					varchar(255),
		SSN							varchar(255),
		Division					varchar(255),
		StatusReason				varchar(255),
		EligibilityGroup			varchar(255),
		Choice						varchar(255),
		DisabilityDate				datetime,
		BenefitBeginDate			datetime,
		ApprovedThruDate			datetime,
		FullTimeRTWDate				datetime,
		WorkRelated					varchar(255),
		WorkType					varchar(255),
		CurrentStatus				varchar(255),
		DateOfBirth					datetime,
		LastWorkDate				datetime,
		ClaimReceivedDate			datetime,
		Zip							varchar(255),
		DeliveryDate				datetime,
		ParentalLeaveBeginDate		datetime,
		ParentalLeaveEndDate		datetime,
		TypeOfLeave					varchar(255),
		Adoption					varchar(255),
		HasApprovedThruDateChg		varchar(255),
		PrimaryDiagnosisCode		varchar(255),
		SecondaryDiagnosisCode		varchar(255),
		DateOfHirePlusOneYear		datetime,
		DisabilityCertifyEndDate	datetime,
		PolicyID					varchar(255),
		ClaimStatusTypeCode			varchar(255),
		ClaimStatusEffectiveDate	datetime,
		ClaimClosedDate				datetime


	)


	insert into #DetailRecords
		Select Distinct
		NULL,												-- RecordType  
		CL.SubscriberID,									-- SubscriberID
		CL.ClaimID,											-- ClaimID  
		rtrim(ME.NameLast) + ', ' 
			+ rtrim(ME.NameFirst) + ' '
			+ left(ME.NameMiddle,1)	,						-- ClaimantName
		CD.NavilinkClaimID ,								-- Claim Number
		replace(ME.SSN,'-','') ,							-- SSN
		left(convert(varchar(255),IA.DivisionID),4) ,		-- Division
		carOCI.OCIStatusReason,								-- Status-Reason 
		IP.EligibilityGroupLabelCode,						-- Eligibility Group
		case when IA.DivisionID is not null 
			then 0
		end,												-- Choice - unsure what to put.
		CI.DisabilityBeginDate,								-- DisabilityDate 
		DateAdd (d, 1, 
				IsNull (STD.UserEliminationPeriodEndDate
					,STD.PlanEliminationPeriodEndDate)),	-- BenefitBeginDate 
		CI.DisabilityCertifyEndDate,						-- Approved through date 
		CI.FullTimeRTWDate,									-- Full time RTW Date.
		CI.OccupationRelatedCode ,					        -- Work Related      
		CI.WorkLevelCode ,									-- Work Type - 
		carOCI.OCICurrentStatus,							-- Current Status 
		ME.BirthDate ,										-- Birthdate
		CI.LastWorkDate,									-- LastWorkDate
		CL.ClaimReceiveDate,								-- ClaimReceiveDate
		convert(varchar(5),Me.Zip),							-- Zip
		CI.ActualMaternityDeliveryDate,						-- Delivery Date
		DateAdd (d, 1, 
				IsNull (STD.UserEliminationPeriodEndDate
					,STD.PlanEliminationPeriodEndDate)),	-- Parental Leave Begin Date - Needs to be updated for delivery moms 
		CI.DisabilityCertifyEndDate,						-- Parental leave End Date - Is this the same as approved thru date...Needs to be updated for delivery moms 
		NULL,												-- Type of Leave
		NULL,												-- Adoption
		NULL,													-- Has Approved-Thru date changed
		CD.PrimaryDiagnosisCode,							-- PrimaryDiagnosisCode 
		CD.SecondaryDiagnosisCode,							-- SecondaryDiagnosisCode 
		dateAdd(year,1,ICI.EmployeeHireDate),				-- DateOfHirePlusOne 
		CI.DisabilityCertifyEndDate	,						-- DisabilityCertifyEndDate 
		IA.PolicyID	,										-- Policy ID
		CS.ClaimStatusTypeCode ,							-- ClaimStatusTypeCode
		CS.ClaimStatusEffectiveDate	,						-- ClaimStatusEffectiveDate
		case
			when CS.ClaimStatusTypeCode in ('TERM','DENIAL','MUERR')
				then CS.ClaimStatusEffectiveDate
		end													-- ClaimClosedDate
	From DataIOClaim CL
	Inner Join DataIOClaimStatus CS  
		On		CL.SubscriberID = CS.SubscriberID  
			and	CL.ClaimID = CS.ClaimID  
			and	CL.mapJobID = CS.mapJobID  
			and	CL.mapDirectionFlag = CS.mapDirectionFlag  
	INNER JOIN carOCIbasClaimStatusMapping carOCI 
		ON	CS.ClaimStatusEventCode= carOCI.BASEventCode 
			AND CS.ClaimStatusReasonCode = carOCI.BASReasonCode 
			AND CS.ClaimStatusTypeCode= carOCI.BASTypeCode
	Inner Join DataIOIndividualAgreement IA
		On		CL.SubscriberID = IA.SubscriberID  
			and	CL.ClaimID = IA.ClaimID  
			and	CL.mapJobID = IA.mapJobID  
			and	CL.mapDirectionFlag = IA.mapDirectionFlag  
	Inner Join DataIOIndividualPlan IP
		On IP.ClaimID = CL.ClaimID  
		And IP.mapJobID = CL.mapJobID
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
	Left Outer Join DataIOInsuredClaimInfo ICI
		On		CL.SubscriberID = ICI.SubscriberID  
			and	CL.ClaimID = ICI.ClaimID  
			and	CL.mapJobID = ICI.mapJobID  
			and	CL.mapDirectionFlag = ICI.mapDirectionFlag  
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
	Inner Join basUser bU
		On		bU.mapClientID = @intClientID
			And bU.mapJobID    = CL.mapJobId
			And bU.UserID      = CL.UserId
	inner join DataIOClaimDiagnosis CD
	   on CL.ClaimID = CD.SourceClaimID
	   and CL.mapJobID = CD.mapJobID
	Inner Join basIndividualName bIN
		On		bIN.mapJobId = bU.mapJobId
			And BIN.CustomerId = bU.CustomerId
	Where CL.mapJobID = @intJobID  
		And CL.mapDirectionFlag = 0  
		And IsNull (CSM.TypeCode,'') <> 'MUERR'
		And (   CSM.EventCode In ('OP','NT')
			 or (     CSM.EventCode   = 'CL'
				 And  Convert (Char(10),CS.BeginRowDate,112) > dateadd(year,-1,@RunDate)))


		UPDATE D    
		SET Division = Division + '-' + RTRIM(PD.FirstDivisionName)      
		FROM #DetailRecords D      
		 INNER JOIN DataIOPolicyDivision PD      
		  ON D.PolicyID = PD.PolicyID      
		  AND D.Division = PD.DivisionID      
		  AND PD.mapJobID = @intJobID

/* lsh 3/18/16 - QC #204580 - Added code O26.90 in addition to O26.9 below.*/

/* lsh 8/22/16 - QC #206446 - Added the following codes '991','991.0','780.92','757','757.0' */

	UPDATE #DetailRecords
	set RecordType = 'PAR'
	where PrimaryDiagnosisCode In ('V20.2','314.01','V61','V61.0','991','991.0','780.92','757','757.0')
			or ((PrimaryDiagnosisCode in ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O26.90','O82')
					OR SecondaryDiagnosisCode IN ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O26.90','O82'))
				and DeliveryDate < '99990101'
				and DateOfHirePlusOneYear <  DeliveryDate
				and DeliveryDate >= '20151008'
				and DisabilityCertifyEndDate <= ParentalLeaveEndDate)

	update #DetailRecords
	Set RecordType = 'STD'
	where RecordType is null

	/* lsh 8/22/16 - QC #206446 - Added the following codes '757','757.0' */

	
	update #DetailRecords
	set TypeOfLeave = 'Primary'
	where PrimaryDiagnosisCode in ( 'V61', 'V61.0', '757','757.0')
	and RecordType = 'PAR'

	/* lsh 8/22/16 - QC #206446 - Added the following codes '780.92' */

	update #DetailRecords
	set TypeOfLeave = 'Secondary'
	where PrimaryDiagnosisCode in ( '314.01','780.92')
	and RecordType = 'PAR'

	/* lsh 8/22/16 - QC #206446 - Added the following codes '991','991.0' */

	update #DetailRecords
	set TypeOfLeave = 'Primary'
		,Adoption = 'Y'
	where PrimaryDiagnosisCode in ( 'V20.2' ,'991','991.0')
	and RecordType = 'PAR'

	update #DetailRecords
	set TypeOfLeave = 'Primary'
		,ParentalLeaveBeginDate =	case
										when DeliveryDate >= '20151008' and DeliveryDate < '20160101'
											then '20160101'
										else  DeliveryDate
									end
		,ParentalLeaveEndDate = dateadd(day,-1,dateadd(week,12,DeliveryDate))
	where RecordType = 'PAR'
		and TypeOfLeave is null

	/* lsh 5/19/16 - QC #205819 - Added logic to reassign to STD if Approved Through Date > ParentalLeaveDate
									and the ParentalLeaveEndDate <= Run Date. */

	update #DetailRecords
	set RecordType = 'STD'
	where RecordType = 'PAR'
	and ApprovedThruDate > ParentalLeaveEndDate
	and ParentalLeaveEndDate <= @RunDate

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
		Field19,
		Field22,
		Field23,
		Field51)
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
		ClaimID,											-- KeyField3
		ClaimantName,										-- ClaimantName
		ClaimNumber ,										-- Claim Number
		SSN ,												-- SSN
		Division ,											-- Division
		StatusReason,										-- Status-Reason 
		EligibilityGroup,									-- Eligibility Group -- Not sure if correct.
		Choice,												-- Choice - unsure what to put.
		Convert (Char, DisabilityDate,101),					-- DateofDisability 
		Convert(varchar(11), 
			BenefitBeginDate,101),							-- BenefitBeginDate 
		Convert (Char, ApprovedThruDate,101),				-- Approved through date 
		Convert (Char, FullTimeRTWDate,101),				-- Full time RTW Date.
		WorkRelated ,								        -- Work Related      
		WorkType ,											-- Work Type - 
		CurrentStatus,										-- Current Status 
		CONVERT(VARCHAR(20),DateOfBirth ,101) ,				-- Birthdate
		Convert (Char, LastWorkDate,101),					-- LastWorkDate
		Convert (Char, ClaimReceivedDate,101),				-- ClaimReceiveDate
		Zip,												-- Zip
		Convert (Char(10),@RunDate,101),					-- RunDate
		ClaimStatusTypeCode ,								-- ClaimStatusTypeCode
		convert(varchar(20),ClaimStatusEffectiveDate,101),	-- ClaimStatusEffectiveDate
		convert(varchar(20),ClaimClosedDate,101)			-- ClaimClosedDate

	from #DetailRecords
	where RecordType = 'STD'

	/******************************************************************  
	  Parental Header Record Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'PAR Header Record Mapping'   

	Select @key = 'PARH' 
 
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
		Field18,
		Field19,
		Field51)
	Select Distinct
		@intJobID,								-- mapJobID  
		@intJobRunLogID,						-- mapJobRunLogID  
		0,										-- mapDirectionFlag  
		@intSystemID,							-- mapSystemID  
		@intClientID,							-- mapClientID  
		'PARHD',								-- mapRecordType  
		NULL,									-- mapActionCode  
		NULL,									-- mapErrorCode  
		@key,									-- KeyField1  
		@key,									-- KeyField2  
		@key,									-- KeyField3
		'Claimant Name'	,						-- Claimant Name
		'Claim Number' ,						-- Claim Number
		'SSN',									-- SSN
		'Status Reason',						-- Status Reason
		'Current Status',						-- Current Status
		'Delivery Date',						-- Delivery Date
		'Parental Leave Begin Date',			-- Parental Leave Begin Date
		'Parental Leave End Date',				-- Parental Leave End Date
		'Full Time RTW Date',					-- Full Time RTW Date
		'Date Last Worked',						-- Date Last worked
		'Type of Leave',						-- Type of Leave
		'Adoption',								-- Adoption
		'Approved-Thru Date',					-- Approved-Thru Date
		'Has Approved-Thru Date Changed',		-- Has Approved-Thru Date Changed
		'Run Date'	,							-- Run Date
		'Claim Status Type Code',				-- Claim Status Type Code
		'Claim Status Effective Date',			-- Claim Status Effective Date
		'Claim Closed Date'						-- Claim Closed Date

	If @@ERROR != 0
		Begin
			Set @intError = 1    
			Goto ERRORHANDLER    
		End

	Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


	/******************************************************************  
	  Parental Detail Record Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'Parental Detail Record Mapping'   
  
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
		Field18,
		Field19,
		Field51)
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
		ClaimID,											-- KeyField3
		ClaimantName,										-- ClaimantName
		ClaimNumber,										-- Claim Number
		SSN,												-- SSN
		StatusReason,										-- Status-Reason 
		CurrentStatus,										-- Current Status 
		Convert (VarChar,
			DeliveryDate,101),								-- Delivery Date
		Convert(varchar(11), 
			ParentalLeaveBeginDate,101),					-- Parental Leave Begin Date - Needs to be updated for delivery moms 
		Convert (Char, ParentalLeaveEndDate,101),			-- Parental leave End Date - Is this the same as approved thru date...Needs to be updated for delivery moms 
		Convert (Char, FullTimeRTWDate,101),				-- Full time RTW Date.
		Convert (Char, LastWorkDate,101),					-- LastWorkDate
		TypeOfLeave,										--  Type of Leave
		Adoption,											-- Adoption
		Convert (Char, ApprovedThruDate,101),				-- Approved through date 
		'',													-- Has Approved-Thru date changed
		Convert (Char(10),@RunDate,101)	,					-- RunDate
		ClaimStatusTypeCode ,								-- ClaimStatusTypeCode
		convert(varchar(20),ClaimStatusEffectiveDate,101),	-- ClaimStatusEffectiveDAte
		convert(varchar(20),ClaimClosedDate,101)			-- ClaimClosedDate
	from #DetailRecords
	where RecordType = 'PAR'

	Return
  
ErrorHandler:  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
 
  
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