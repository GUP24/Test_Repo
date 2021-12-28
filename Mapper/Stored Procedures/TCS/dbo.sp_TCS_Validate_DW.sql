Create Procedure stage.sp_TCS_Validate_DW (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the Teradata Warehouse records

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Seamus Cunningham May 22, 2020

History:  Jay Buckley 8/2/2021 update in rule 1108, created new temporary Coverage table to
			exclude Coverage records identified with errors 1032 and 1036
			Jay 9/8/2021 TASK0562033 Moved rule 1138 to this SP allowing the 
			the retention of the SP Eff DT prior to this.
Notes: 


Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int

Set @intEmployersID = 60000
Set @intJobsID = 7395
Set @intLogLoadID = -1
Set @intTestMode = 1

EXEC dbo.sp_TCS_Validate_Coverage @intEmployersID,
									@intJobsID,
									@intLogLoadID,
									@intTestMode
*******************************************************************/

Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)
Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(200)

Set NoCount On

Set @varStoredProc = object_name(@@procid)

Begin Try

	/*****************************************************************************
	Create and Initialize addtional variables
	******************************************************************************/
	Declare @varRecordType varchar(2)
	Declare @varRuleNumber varchar(10)
	Declare @varErrorMSG varchar(500)
	Declare @intSeverity int
	Declare @varFieldName varchar(100)
	Declare @varHdrCustomerNumber varchar(9)
	Declare @intRecCnt int
	Declare @intDupCnt int
	Declare @intTCSAuditLogID int
	
	Declare @intDataID int
	Set	@intDataID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')
											
	Set @varrecordType = '03'
	Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
								Where  mapJobsID = @intJobSID  
								AND KeyValue = 'TCSAuditLogID')
									
	/*****************************************************************************
	Get Cutomer Number from Header
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from Header'
									
	Select @varHdrCustomerNumber = CustomerNumber
		From DataIOTCSValidationHeader
	Where mapJobID = @intJobSID
		AND mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/******************************************************************************************
	Rule 1007: 
	If member has a Product code that = Critical Illness (822) or Accident (824) or Hospital (825) 
	and if the file has an Effective Date of EE Coverage 
	and the member has an Active existing EE Coverage Effective Date in the Teradata Data Warehouse tables 
	and it does not match the Effective Date of EE Coverage 
	then do not update the existing coverage effective date and print message 

	Note: A null (blank) effective date should be handled like a value and the stored Effective Date should remain. (this logic is not currently incoporated in EVE)
	Note: Active means no coverage term date for the product.
	Note: Display in the message all product codes that trigger the rule
	Note: The date from the Effective Date of Employee Coverage in the Teradata Data Warehouse Table will be passed downstream to the TCS database instead of the date on the file.

	Display Message:

	Member's Employee Coverage Effective Date of [01]MM/DD/YYYY does not match inforce record date of [02]MM/DD/YYYY. 
	Record Coverage Effective Date will not be updated.
	Note: Product codes trigger message
	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1007'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1007'

	Select @varFieldName = Field2,
	@varErrorMSG = Field3,
	@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1007 
	*************************************************************************/	

	Select 
	T10.mapJobID,
	T10.CustomerNumber,
	T10.EmployeeID,
	T10.EmployeeTaxpayerID,

	T15.MapRecordID,
	T15.Product,
	T15.Policy,	
	T15.Division,	
	T15.PolicyEligibilityGroupClass,	
	T15.Choice,
	
	case when isdate(T15.EffectiveDateofEmployeeCoverage) = 1 then
		FORMAT(cast(T15.EffectiveDateofEmployeeCoverage as date), 'MM/dd/yyyy') 
	Else T15.EffectiveDateofEmployeeCoverage End as FILE_EffectiveDateofEmployeeCoverage,

	FORMAT(cast(DW.IndividualCoverageEffectiveDate as date), 'MM/dd/yyyy') as DW_EffectiveDateofEmployeeCoverage,

	DW.IndividualCoverageTerminationDate

	into #Tmp_Rule_1007
	FROM [dbo].[DataIOTCSValidationDemo] T10			/*Member Demographic - 02 */

	INNER JOIN [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
	ON T10.CustomerNumber = T15.CustomerNumber
	AND T10.EmployeeID = T15.EmployeeID
	AND T10.mapJobID = T15.mapJobID

	Left Join [dbo].[tcs_EVE_DW] DW						/* Teradata Data Warehouse tables */
	on DW.mapJobID = T15.mapJobID
	And DW.CustomerNumber = T15.CustomerNumber
	And DW.EmployeeID = T15.EmployeeID
	And DW.ProductID = T15.Product	
	And DW.PolicyID = T15.Policy
	And DW.DivisionID = T15.Division

	Where 
	T10.mapJobID = @intJobsID
	and T10.mapErrorCode is null
	and T15.mapErrorCode is null
	and T15.Product in ('0822','0824','0825')								/* Critical Illness (822) or Accident (824) or Hospital (825)  */
	and isnull(DW.IndividualCoverageEffectiveDate,'') <> ''			/* Has an Active existing EE Coverage Effective Date in Teradata */
	and isnull(DW.IndividualCoverageTerminationDate,'') = ''		/* Active means no coverage term date for the product */
	and isnull(T15.CoverageTerminationDate,'') = ''					/* Active means no coverage term date for the product */

	/* not matching  Effective Date of EE Coverage */
	and Cast(FORMAT(cast(DW.IndividualCoverageEffectiveDate as date), 'MM/dd/yyyy') as Varchar) <> 
	Cast(
	case when isdate(T15.EffectiveDateofEmployeeCoverage) = 1 then
		FORMAT(cast(T15.EffectiveDateofEmployeeCoverage as date), 'MM/dd/yyyy') 
	Else T15.EffectiveDateofEmployeeCoverage End 
	as Varchar)


	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1007 
	*************************************************************************/	

	Insert INTO mapTCSErrorLog
		(mapAuditLogID,
		mapJobID,
		mapRecordType,
		EmployeeID,
		UniqueName,
		UniqueValue,
		RuleNumber,
		ErrorDescription,
		Severity,
		FieldName,
		FieldValue)
	Select
		@intTCSAuditLogID,
		@intJobsID,
		@varRecordType,
		TMP.EmployeeID,
		'EmployeeID/Product',
		RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
		@varRuleNumber,
		Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.FILE_EffectiveDateofEmployeeCoverage,'')),'[02]MM/DD/YYYY',isnull(TMP.DW_EffectiveDateofEmployeeCoverage,'')) as ErrorMSG,
		@intSeverity,
		NULL,
		NULL
	From #Tmp_Rule_1007 TMP

	/*************************************************************************
	The date from the Effective Date of Employee Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	
	update T15
	set T15.EffectiveDateofEmployeeCoverage = TMP.DW_EffectiveDateofEmployeeCoverage
	from DataIOTCSValidationCoverage T15
	Join #Tmp_Rule_1007 TMP
	On TMP.mapJobID	= T15.mapJobID
	And TMP.MapRecordID	= T15.MapRecordID
	And TMP.CustomerNumber = T15.CustomerNumber
	And TMP.EmployeeID = T15.EmployeeID
	And TMP.Product = T15.Product	
	And TMP.Policy = T15.Policy
	And TMP.Division = T15.Division

	Set @varLogMsg = 'Rule 1007 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1007

	/******************************************************************************************
	Rule 1035: 
	If member has a Product code that = Critical Illness (822) or Accident (824) or Hospital (825) 
		and if the file has an Spouse Effective Date
		and the member has an existing Active Spouse Coverage Effective date in Teradata Data Warehouse tables 
		and it does not match the Effective Date of Spouse Coverage then do not update the existing coverage effective date and print message. 

	Note: A Null (blank) effective date  should be handled like a value and the stored Effective Date should remain.
	Note: Active means no coverage term date for the product.
	Note: display in the message all product codes that trigger the rule
	Note: The date from the Spouse Effective Date in the Merlin Extension Table will be passed downstream to the TCS database instead of the date on the file.
	Note: The Merlin Extension Tables only contain Accident and CI Issue Age data, not CI AA.

	Display Message:
	Member's Spouse Coverage Effective Date of [01]MM/DD/YYYY does not match inforce record date of [02]MM/DD/YYYY.  Record Coverage Effective Date will not be updated.
	Note: Product codes trigger message

	******************************************************************************************/
	
	Set @varLogMsg = 'Begin Rule 1035'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1035'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1035
	*************************************************************************/	

	Select 
		T10.mapJobID,
		T10.CustomerNumber,
		T10.EmployeeID,
		T10.EmployeeTaxpayerID,

		T15.MapRecordID,
		T15.Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
	
		case when isdate(T15.SpouseEffectiveDateofCoverage) = 1 then
			FORMAT(cast(T15.SpouseEffectiveDateofCoverage as date), 'MM/dd/yyyy') 
		Else T15.SpouseEffectiveDateofCoverage End as FILE_SpouseEffectiveDateofCoverage,

		FORMAT(cast(DW.SpouseCoverageEffectiveDate as date), 'MM/dd/yyyy') as DW_SpouseEffectiveDateofCoverage,

		DW.SpouseCoverageTerminationDate

	into #Tmp_Rule_1035
	FROM [dbo].[DataIOTCSValidationDemo] T10			/*Member Demographic - 02 */

	INNER JOIN [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON T10.CustomerNumber = T15.CustomerNumber
		AND T10.EmployeeID = T15.EmployeeID
		AND T10.mapJobID = T15.mapJobID

	Left Join [dbo].[tcs_EVE_DW] DW						/* Teradata Data Warehouse tables */
		on DW.mapJobID = T15.mapJobID
		And DW.CustomerNumber = T15.CustomerNumber
		And DW.EmployeeID = T15.EmployeeID
		And DW.ProductID = T15.Product	
		And DW.PolicyID = T15.Policy
		And DW.DivisionID = T15.Division

	Where 
		T10.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		and T15.Product in ('0822','0824','0825')							/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and isnull(DW.SpouseCoverageEffectiveDate,'') <> ''			/* Has an Active existing Spouse Coverage Effective Date in Teradata */
		and isnull(DW.SpouseCoverageTerminationDate,'') = ''			/* Active means no Spouse coverage term date for the product */
		and isnull(T15.SpouseTerminationDate,'') = ''					/* Active means no coverage term date for the product */

		/* not matching Effective Date of Spouse Coverage */
		and Cast(FORMAT(cast(DW.SpouseCoverageEffectiveDate as date), 'MM/dd/yyyy') as Varchar) <> 
		Cast(
		case when isdate(T15.SpouseEffectiveDateofCoverage) = 1 then
			FORMAT(cast(T15.SpouseEffectiveDateofCoverage as date), 'MM/dd/yyyy') 
		Else T15.SpouseEffectiveDateofCoverage End 
		as Varchar)

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1035
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.FILE_SpouseEffectiveDateofCoverage,'')),'[02]MM/DD/YYYY',isnull(TMP.DW_SpouseEffectiveDateofCoverage,'')) as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1035 TMP

	/*************************************************************************
	The date from the Effective Date of Spouse Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	
	update T15
	set T15.SpouseEffectiveDateofCoverage = TMP.DW_SpouseEffectiveDateofCoverage
	from DataIOTCSValidationCoverage T15
	Join #Tmp_Rule_1035 TMP
		On TMP.mapJobID	= T15.mapJobID
		And TMP.MapRecordID	= T15.MapRecordID
		And TMP.CustomerNumber = T15.CustomerNumber
		And TMP.EmployeeID = T15.EmployeeID
		And TMP.Product = T15.Product	
		And TMP.Policy = T15.Policy
		And TMP.Division = T15.Division


	Set @varLogMsg = 'Rule 1035 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1035

--- Jay added this code 9/8/2021 that was copied from the Coverage record SP.
		/*****************************************************************************
		Update Spouse Indicator if blank and Spouse Coverage is present and Term is empty
		******************************************************************************/
		Set @varLogMsg = 'Rule 1138 - Update Spouse Indicator when blank'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Update COV
			Set COV.SpouseIndicator = 'Y'
		From DataIOTCSValidationCoverage COV
		Where mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			AND COV.Product in ('0822','0824','0825')
			---AND COV.SpouseIndicator = ' '	TASK0562033 
			AND COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
	/******************************************************************************************
	Rule 1041: 
	If member has a Product code that = Accident (824) or Hospital (825) 
	and if the file has and Child Effective Date 
	and the member has an Active existing Child Coverage Effective date in the Teradata Data Warehouse tables 
	and it does not match the Child Effective Date of Coverage then do not update the existing coverage effective date and print message 

	Note: A Null (blank) effective date  should be handled like a value and the stored Effective Date should remain.
	Note: Active means no coverage term date for the product.
	Note: display in the message all product codes that trigger the rule
	Note: The date from the Child Effective Date in theTeradata Data Warehouse Table will be passed downstream to the TCS database instead of the date on the file.

	Display Message:
	Member's Child Coverage Effective Date of MM/DD/YYYY does not match inforce record date of  MM/DD/YYYY.  Record Coverage Effective Date will not be updated.
	Note: Product codes trigger message

	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1041'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1041'

	Select @varFieldName = Field2,
	@varErrorMSG = Field3,
	@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1041
	*************************************************************************/	

	Select 
	T10.mapJobID,
	T10.CustomerNumber,
	T10.EmployeeID,
	T10.EmployeeTaxpayerID,

	T15.MapRecordID,
	T15.Product,
	T15.Policy,	
	T15.Division,	
	T15.PolicyEligibilityGroupClass,	
	T15.Choice,
	
	case when isdate(T15.ChildEffectiveDateofCoverage) = 1 then
		FORMAT(cast(T15.ChildEffectiveDateofCoverage as date), 'MM/dd/yyyy') 
	Else T15.ChildEffectiveDateofCoverage End as FILE_ChildEffectiveDateofCoverage,

	FORMAT(cast(DW.ChildCoverageEffectiveDate as date), 'MM/dd/yyyy') as DW_ChildCoverageEffectiveDate,

	DW.ChildCoverageTerminationDate

	into #Tmp_Rule_1041
	FROM [dbo].[DataIOTCSValidationDemo] T10			/*Member Demographic - 02 */

	INNER JOIN [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
	ON T10.CustomerNumber = T15.CustomerNumber
	AND T10.EmployeeID = T15.EmployeeID
	AND T10.mapJobID = T15.mapJobID

	Left Join [dbo].[tcs_EVE_DW] DW						/* Teradata Data Warehouse tables */
	on DW.mapJobID = T15.mapJobID
	And DW.CustomerNumber = T15.CustomerNumber
	And DW.EmployeeID = T15.EmployeeID
	And DW.ProductID = T15.Product	
	And DW.PolicyID = T15.Policy
	And DW.DivisionID = T15.Division

	Where 
	T10.mapJobID = @intJobsID
	and T10.mapErrorCode is null
	and T15.mapErrorCode is null
	and T15.Product in ('0824','0825')	/* Jay removed 822 on 10/14/2020 */
	---and T15.Product in ('0822','0824','0825')							/* Critical Illness (822) or Accident (824) or Hospital (825)  */
	and isnull(DW.ChildCoverageEffectiveDate,'') <> ''			/* Has an Active existing Spouse Coverage Effective Date in Teradata */
	and isnull(DW.ChildCoverageTerminationDate,'') = ''				/* Active means no Spouse coverage term date for the product */
	and isnull(T15.ChildTerminationDate,'') = ''					/* Active means no coverage term date for the product */

	/* not matching Effective Date of Child Coverage */
	and Cast(FORMAT(cast(DW.ChildCoverageEffectiveDate as date), 'MM/dd/yyyy') as Varchar) <> 
	Cast(
	case when isdate(T15.ChildEffectiveDateofCoverage) = 1 then
		FORMAT(cast(T15.ChildEffectiveDateofCoverage as date), 'MM/dd/yyyy') 
	Else T15.ChildEffectiveDateofCoverage End 
	as Varchar)

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1041 
	*************************************************************************/	

	Insert INTO mapTCSErrorLog
		(mapAuditLogID,
		mapJobID,
		mapRecordType,
		EmployeeID,
		UniqueName,
		UniqueValue,
		RuleNumber,
		ErrorDescription,
		Severity,
		FieldName,
		FieldValue)
	Select
		@intTCSAuditLogID,
		@intJobsID,
		@varRecordType,
		TMP.EmployeeID,
		'EmployeeID/Product',
		RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
		@varRuleNumber,
		Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.FILE_ChildEffectiveDateofCoverage,'')),'[02]MM/DD/YYYY',isnull(TMP.DW_ChildCoverageEffectiveDate,'')) as ErrorMSG,
		@intSeverity,
		NULL,
		NULL
	From #Tmp_Rule_1041 TMP

	/*************************************************************************
	The date from the Effective Date of Child Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	
	update T15
	set T15.ChildEffectiveDateofCoverage = TMP.DW_ChildCoverageEffectiveDate
	from DataIOTCSValidationCoverage T15
	Join #Tmp_Rule_1041 TMP
	On TMP.mapJobID	= T15.mapJobID
	And TMP.MapRecordID	= T15.MapRecordID
	And TMP.CustomerNumber = T15.CustomerNumber
	And TMP.EmployeeID = T15.EmployeeID
	And TMP.Product = T15.Product	
	And TMP.Policy = T15.Policy
	And TMP.Division = T15.Division

	Set @varLogMsg = 'Rule 1041 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1041

	/************* Start of code added 12/14/2020 by Jay ***************/
	/******************************************************************************************
	Rule 1107:							Rule added by Jay 12/14/2020
	If Product = Critical Illness (822) or Accident (824) or Hospital (825) and if the employee 
		has a coverage termination date in DW and the Coverage Effective Date on the file is 
		less than stored termination date then change the Coverage Effective Date on the file 
		to match the stored Effective date and trigger the message.

		
	NOTE:  This rule ensures that when there is not a gap in coverage the effective date passed 
		downstream keeps the original Eff Date, but does not force the to provide the origial Eff Date.
	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1107'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1107'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1107
	*************************************************************************/	

	Select 

		DW.mapJobID,
		DW.CustomerNumber,
		DW.EmployeeID,
		DW.TaxpayerID,

		T15.MapRecordID,
		Right('0000' + cast( DW.ProductID as Varchar), 4) as Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
		T15.EffectiveDateofEmployeeCoverage,
	
		DW.IndividualCoverageEffectiveDate,
		DW.IndividualCoverageTerminationDate

	into #Tmp_Rule_1107
	FROM [dbo].[tcs_EVE_DW] DW							/* Teradata Data Warehouse tables */ 

	Left Join [dbo].[DataIOTCSValidationDemo] T10		/*Member Demographic - 02 */			
		on DW.mapJobID = T10.mapJobID
		And DW.CustomerNumber = T10.CustomerNumber
		And DW.EmployeeID = T10.EmployeeID


	Left Join [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON DW.CustomerNumber = T15.CustomerNumber
		AND DW.EmployeeID = T15.EmployeeID
		AND DW.mapJobID = T15.mapJobID
		And DW.ProductID = T15.Product	
	
	Left Outer Join [dbo].[mapTCSErrorLog] ERR
		On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + T15.Product
		And ERR.RuleNumber IN ('1006','1008')

	Where 
		DW.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		And ERR.RuleNumber is NULL
		and DW.ProductID in ('0822','0824','0825')					/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and isnull(DW.IndividualCoverageTerminationDate,'') != ''
		and T15.EffectiveDateofEmployeeCoverage != NULL				/* Jay 1/20/2021 */
		and T15.EffectiveDateofEmployeeCoverage != DW.IndividualCoverageEffectiveDate
		and T15.EffectiveDateofEmployeeCoverage < DW.IndividualCoverageTerminationDate

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1107
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + cast(TMP.Product as varchar),
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.EffectiveDateofEmployeeCoverage,'')),
						'[02]MM/DD/YYYY',isnull(CONVERT(VARCHAR,IndividualCoverageEffectiveDate,101),''))
						as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1107 TMP

	/*************************************************************************
	The date from the Effective Date of Employee Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	
	update T15
		set T15.EffectiveDateofEmployeeCoverage = CONVERT(VARCHAR,TMP.IndividualCoverageEffectiveDate,101)
	from DataIOTCSValidationCoverage T15
		Join #Tmp_Rule_1107 TMP
			On TMP.mapJobID	= T15.mapJobID
				And TMP.MapRecordID	= T15.MapRecordID
				And TMP.CustomerNumber = T15.CustomerNumber
				And TMP.EmployeeID = T15.EmployeeID
				And TMP.Product = T15.Product	
				And TMP.Policy = T15.Policy
				And TMP.Division = T15.Division
				And T15.EffectiveDateofEmployeeCoverage is not NULL		--- Jay 1/20/2021

	Set @varLogMsg = 'Rule 1107 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1107

	/******************************************************************************************
	Rule 1108:							Rule added by Jay 12/14/2020
	If Product = Critical Illness (822) or Accident (824) or Hospital (825) and if the Spouse has a
		coverage termination date in DW and the Spouse Coverage Effective Date on the file is less 
		than stored Spouse termination date then change the Spouse Coverage Effective Date on the 
		file to match the stored Spouse Coverage Effective date and trigger the message.

	Note:  This rule ensures that when there is not a gap in coverage the effective date passed
		downstream keeps the original Eff Date, but does not force the to provide the original Eff Date.
	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1108'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1108'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load #Tmp_coverage table with only coverage records not having errors 1032 or 1036
	Added by Jay 8/2/2021
	*************************************************************************/	
	Select T15.*
		Into #Tmp_Coverage_1108
		from [dbo].[DataIOTCSValidationCoverage] T15
		Left Outer Join [dbo].[mapTCSErrorLog] ERR
			On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
			And ERR.RuleNumber IN ('1032','1036')	--- Added the SP Eff and Trm errors
	Where Err.RuleNumber is NULL

	/*************************************************************************
	Load records into #Tmp_Rule_1108
	*************************************************************************/	

	Select 

		DW.mapJobID,
		DW.CustomerNumber,
		DW.EmployeeID,
		DW.TaxpayerID,

		T15.MapRecordID,
		Right('0000' + cast( DW.ProductID as Varchar), 4) as Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
		T15.SpouseEffectiveDateofCoverage,
	
		DW.SpouseCoverageEffectiveDate,
		DW.SpouseCoverageTerminationDate

	into #Tmp_Rule_1108
	FROM [dbo].[tcs_EVE_DW] DW							/* Teradata Data Warehouse tables */ 

	Left Join [dbo].[DataIOTCSValidationDemo] T10		/*Member Demographic - 02 */			
		on DW.mapJobID = T10.mapJobID
		And DW.CustomerNumber = T10.CustomerNumber
		And DW.EmployeeID = T10.EmployeeID

	--- Update by Jay to now use the #Tmp_coverage table
	Left Join #Tmp_Coverage_1108 T15
	---Left Join [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON DW.CustomerNumber = T15.CustomerNumber
		AND DW.EmployeeID = T15.EmployeeID
		AND DW.mapJobID = T15.mapJobID
		And DW.ProductID = T15.Product	

	Left Outer Join [dbo].[mapTCSErrorLog] ERR
		On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + T15.Product
		And ERR.RuleNumber IN ('1114')		--- original code before Jay changed 8/2/21

	Where 
		DW.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		And ERR.RuleNumber is NULL
		and DW.ProductID in ('0822','0824','0825')					/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and isnull(DW.SpouseCoverageTerminationDate,'') != '' 
		and T15.SpouseEffectiveDateofCoverage != ''
		and T15.SpouseEffectiveDateofCoverage != DW.SpouseCoverageEffectiveDate
		and T15.SpouseEffectiveDateofCoverage < DW.SpouseCoverageTerminationDate

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1108
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + cast(TMP.Product as varchar),
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.SpouseEffectiveDateofCoverage,'')),
						'[02]MM/DD/YYYY',isnull(CONVERT(VARCHAR,TMP.SpouseCoverageEffectiveDate,101),'')) 
						as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1108 TMP

	/*************************************************************************
	The date from the Effective Date of Spouse Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	

	update T15
		set T15.SpouseEffectiveDateofCoverage = CONVERT(VARCHAR,TMP.SpouseCoverageEffectiveDate,101)
	from DataIOTCSValidationCoverage T15
		Join #Tmp_Rule_1108 TMP
			On TMP.mapJobID	= T15.mapJobID
				And TMP.MapRecordID	= T15.MapRecordID
				And TMP.CustomerNumber = T15.CustomerNumber
				And TMP.EmployeeID = T15.EmployeeID
				And TMP.Product = T15.Product	
				And TMP.Policy = T15.Policy
				And TMP.Division = T15.Division

	Set @varLogMsg = 'Rule 1108 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1108
	Drop table #Tmp_Coverage_1108 --- Jay added 8/2/21

	/******************************************************************************************
	Rule 1109:							Rule added by Jay 12/14/2020
	If Product = Accident (824) or Hospital (825) and if the Child has a coverage termination 
		date in DW and the Child Coverage Term date on the file is is less than the stored Child 
		termination date then change the Child Coverage Effective Date on the file to match the 
		stored Child Coverage Effective date and trigger the message.

	NOTE:  This rule ensures that when there is not a gap in coverage the effective date passed 
		downstream keeps the original Eff Date, but does not force the to provide the original Eff Date.
	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1109'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1109'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load #Tmp_coverage table with only coverage records not having errors 1038 or 1042
	Added by Jay 8/2/2021
	*************************************************************************/	
	Select T15.*
		Into #Tmp_Coverage_1109
		from [dbo].[DataIOTCSValidationCoverage] T15
		Left Outer Join [dbo].[mapTCSErrorLog] ERR
			On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
			And ERR.RuleNumber IN ('1038','1042')	--- Added the SP Eff and Trm errors
	Where Err.RuleNumber is NULL


	/*************************************************************************
	Load records into #Tmp_Rule_1109
	*************************************************************************/	

	Select 

		DW.mapJobID,
		DW.CustomerNumber,
		DW.EmployeeID,
		DW.TaxpayerID,

		T15.MapRecordID,
		Right('0000' + cast( DW.ProductID as Varchar), 4) as Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
		T15.ChildEffectiveDateofCoverage,
	
		DW.ChildCoverageEffectiveDate,
		DW.ChildCoverageTerminationDate

	into #Tmp_Rule_1109
	FROM [dbo].[tcs_EVE_DW] DW							/* Teradata Data Warehouse tables */ 

	Left Join [dbo].[DataIOTCSValidationDemo] T10		/*Member Demographic - 02 */			
		on DW.mapJobID = T10.mapJobID
		And DW.CustomerNumber = T10.CustomerNumber
		And DW.EmployeeID = T10.EmployeeID

	--- Update by Jay to now use the #Tmp_coverage table
	Left Join #Tmp_Coverage_1109 T15
	---Left Join [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON DW.CustomerNumber = T15.CustomerNumber
		AND DW.EmployeeID = T15.EmployeeID
		AND DW.mapJobID = T15.mapJobID
		And DW.ProductID = T15.Product	

	Left Outer Join [dbo].[mapTCSErrorLog] ERR
		On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + T15.Product
		And ERR.RuleNumber IN ('1038')

	Where 
		DW.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		And ERR.RuleNumber is NULL
		and DW.ProductID in ('0824','0825')					/* Accident (824) or Hospital (825)  */
		and isnull(DW.ChildCoverageTerminationDate,'') != '' 
		and T15.ChildEffectiveDateofCoverage != ''
		and T15.ChildEffectiveDateofCoverage != DW.ChildCoverageEffectiveDate
		and T15.ChildEffectiveDateofCoverage < DW.ChildCoverageTerminationDate

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1109
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + cast(TMP.Product as varchar),
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.ChildEffectiveDateofCoverage,'')),
						'[02]MM/DD/YYYY',isnull(CONVERT(VARCHAR,TMP.ChildCoverageEffectiveDate,101),'')) 
						as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1109 TMP

	/*************************************************************************
	The date from the Effective Date of Child Coverage in the Teradata Data Warehouse Table 
	will be passed downstream to the TCS database instead of the date on the file.
	*************************************************************************/	
	update T15
		set T15.ChildEffectiveDateofCoverage = CONVERT(VARCHAR,TMP.ChildCoverageEffectiveDate,101)
	from DataIOTCSValidationCoverage T15
		Join #Tmp_Rule_1109 TMP
			On TMP.mapJobID	= T15.mapJobID
				And TMP.MapRecordID	= T15.MapRecordID
				And TMP.CustomerNumber = T15.CustomerNumber
				And TMP.EmployeeID = T15.EmployeeID
				And TMP.Product = T15.Product	
				And TMP.Policy = T15.Policy
				And TMP.Division = T15.Division

	Set @varLogMsg = 'Rule 1109 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1109
	Drop table #Tmp_coverage_1109	--- added by Jay 8/2/2021

	/*********** end of Code added 12/14/2020 by Jay****************/

	/******************************************************************************************
	Rule 1050: 
	If Product = Critical Illness (822) or Accident (824) or Hospital (825) 
		and the members are found in the Teradata Data Warehouse Tables without a Termination Date, 
		and are not on the file, then display the members name and Employee ID Type (EE_ID) or SSN

	Note: for this comparison we should be looking at the EE, SP and CH coverage if applicable.

	Note: The Merlin Extension Tables only contain Accident and CI Issue Age data, not CI AA.

	Display Message:
		Existing Member record was not found on the Eligibility File.
	******************************************************************************************/

	Set @varLogMsg = 'Begin Rule 1050'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1050'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1050 
	*************************************************************************/	

	Select 

		DW.mapJobID,
		DW.CustomerNumber,
		DW.EmployeeID,
		DW.TaxpayerID,

		T15.MapRecordID,
		Right('0000' + cast( DW.ProductID as Varchar), 4) as Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
	
		DW.IndividualCoverageTerminationDate,
		DW.SpouseCoverageTerminationDate,
		DW.ChildCoverageTerminationDate

	into #Tmp_Rule_1050
	FROM [dbo].[tcs_EVE_DW] DW							/* Teradata Data Warehouse tables */ 

	Left Join [dbo].[DataIOTCSValidationDemo] T10		/*Member Demographic - 02 */			
		on DW.mapJobID = T10.mapJobID
		And DW.CustomerNumber = T10.CustomerNumber
		And DW.EmployeeID = T10.EmployeeID


	Left Join [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON DW.CustomerNumber = T15.CustomerNumber
		AND DW.EmployeeID = T15.EmployeeID
		AND DW.mapJobID = T15.mapJobID
		And DW.ProductID = T15.Product	
---		And DW.PolicyID = T15.Policy
---		And DW.DivisionID = T15.Division

	Where 
		DW.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		and DW.ProductID in ('0822','0824','0825')							/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and isnull(T15.EmployeeID,'') = ''							/* not on the file */

		/* found in the Teradata Data Warehouse Tables without a Termination Date  */
		and (
			 (isnull(DW.IndividualCoverageTerminationDate,'') = '' and isnull(DW.IndividualCoverageEffectiveDate,'') <> '')		
			 Or 
			 (isnull(DW.SpouseCoverageTerminationDate,'') = '' and isnull(DW.SpouseCoverageEffectiveDate,'') <> '')	
			 Or
			 (isnull(DW.ChildCoverageTerminationDate,'') = '' and isnull(DW.ChildCoverageEffectiveDate,'') <> '')	
		)


	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1050
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + cast(TMP.Product as varchar),
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1050 TMP

	Set @varLogMsg = 'Rule 1050 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1050

	/******************************************************************************************
	Rule 1051: 
	If Product = Critical Illness (822) or Accident (824) or Hospital (825) 
		and if Member is found in the Merlin Extension Tables 
		and does not have a termination date 
		and any of the following information does not match:
		EE DOB

		then trigger the message  


	Display Message:
	Member's Employee DOB of [1]MM/DD/YYYY does not match our records of [2]MM/DD/YYYY - please confirm this is correct.

	******************************************************************************************/
	
	Set @varLogMsg = 'Begin Rule 1051'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1051'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1051 
	*************************************************************************/	

	Select 
		T10.mapJobID,
		T10.CustomerNumber,
		T10.EmployeeID,
		T10.EmployeeTaxpayerID,

		T15.MapRecordID,
		T15.Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
	
		case when isdate(T10.DateofBirth) = 1 then
			FORMAT(cast(T10.DateofBirth as date), 'MM/dd/yyyy') 
		Else T10.DateofBirth End as FILE_DateofBirth,

		FORMAT(cast(DW.BirthDate as date), 'MM/dd/yyyy') as DW_BirthDate,

		DW.IndividualCoverageTerminationDate

	into #Tmp_Rule_1051
	FROM [dbo].[DataIOTCSValidationDemo] T10			/*Member Demographic - 02 */

	INNER JOIN [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON T10.CustomerNumber = T15.CustomerNumber
		AND T10.EmployeeID = T15.EmployeeID
		AND T10.mapJobID = T15.mapJobID

	Left Join [dbo].[tcs_EVE_DW] DW						/* Teradata Data Warehouse tables */
		on DW.mapJobID = T15.mapJobID
		And DW.CustomerNumber = T15.CustomerNumber
		And DW.EmployeeID = T15.EmployeeID
		And DW.ProductID = T15.Product	
		And DW.PolicyID = T15.Policy
		And DW.DivisionID = T15.Division

	Where 
		T10.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		and T15.Product in ('0822','0824','0825')							/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and IsNull(DW.IndividualCoverageTerminationDate,'') = ''	/* Active means no coverage term date for the product */
		and IsNull(DW.BirthDate,'') <> ''

		/* not matching Birth Date */
		and Cast(FORMAT(cast(DW.BirthDate as date), 'MM/dd/yyyy') as Varchar) <> 
		Cast(
		case when isdate(T10.DateofBirth) = 1 then
			FORMAT(cast(T10.DateofBirth as date), 'MM/dd/yyyy') 
		Else T10.DateofBirth End 
		as Varchar)

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1051
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.FILE_DateofBirth,'')),'[02]MM/DD/YYYY',isnull(TMP.DW_BirthDate,'')) as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1051 TMP


	Set @varLogMsg = 'Rule 1051 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1051

	/******************************************************************************************
	Rule 1052: 
		If Product = Critical Illness (822) or Accident (824) or Hospital (825) 
		and if Member is found in the Merlin Extension Tables 
		and does not have a Termination Date 
		and any of the following information does not match:
		SP DOB
		then trigger the message 

	Display Message:
	Member's SP DOB of [1]MM/DD/YYYY does not match our records of [2]MM/DD/YYYY - please confirm this is correct.
	******************************************************************************************/
		
	Set @varLogMsg = 'Begin Rule 1052'
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Get the Rule, message and severity from Job Data Config 
	*************************************************************************/	
	Set @varRuleNumber = '1052'

	Select @varFieldName = Field2,
		@varErrorMSG = Field3,
		@intSeverity = Cast(Field4 AS INT)
	from mapJobDataConfig
	Where mapJobDataConfigDetailID = @intDataID
		AND Field1 = @varRuleNumber

	/*************************************************************************
	Load records into #Tmp_Rule_1052
	*************************************************************************/	

	Select 
		T10.mapJobID,
		T10.CustomerNumber,
		T10.EmployeeID,
		T10.EmployeeTaxpayerID,

		T15.MapRecordID,
		T15.Product,
		T15.Policy,	
		T15.Division,	
		T15.PolicyEligibilityGroupClass,	
		T15.Choice,
	
		case when isdate(T10.SpouseDateofBirth) = 1 then
			FORMAT(cast(T10.SpouseDateofBirth as date), 'MM/dd/yyyy') 
		Else T10.SpouseDateofBirth End as FILE_SpouseBirthDate,

		FORMAT(cast(DW.SpouseBirthDate as date), 'MM/dd/yyyy') as DW_SpouseBirthDate,

		DW.IndividualCoverageTerminationDate

	into #Tmp_Rule_1052
	FROM [dbo].[DataIOTCSValidationDemo] T10			/*Member Demographic - 02 */

	INNER JOIN [dbo].[DataIOTCSValidationCoverage] T15	/*Member Coverages - 03 - One-to-Many Join*/
		ON T10.CustomerNumber = T15.CustomerNumber
		AND T10.EmployeeID = T15.EmployeeID
		AND T10.mapJobID = T15.mapJobID

	Left Join [dbo].[tcs_EVE_DW] DW						/* Teradata Data Warehouse tables */
		on DW.mapJobID = T15.mapJobID
		And DW.CustomerNumber = T15.CustomerNumber
		And DW.EmployeeID = T15.EmployeeID
		And DW.ProductID = T15.Product	
		And DW.PolicyID = T15.Policy
		And DW.DivisionID = T15.Division

	Where 
		T10.mapJobID = @intJobsID
		and T10.mapErrorCode is null
		and T15.mapErrorCode is null
		and IsNull(DW.SpouseBirthDate,'') <> ''
		and T15.Product in ('0822','0824','0825')						/* Critical Illness (822) or Accident (824) or Hospital (825)  */
		and IsNull(DW.SpouseCoverageTerminationDate,'') = ''	/* Active means no Spouse coverage term date for the product  */
	
		/* not matching Effective Date of Spouse Coverage */
		and Cast(FORMAT(cast(DW.SpouseBirthDate as date), 'MM/dd/yyyy') as Varchar) <> 
		Cast(
		case when isdate(T10.SpouseDateofBirth) = 1 then
			FORMAT(cast(T10.SpouseDateofBirth as date), 'MM/dd/yyyy') 
		Else T10.SpouseDateofBirth End 
		as Varchar)

	/*************************************************************************
	Insert a record into mapTCSErrorLog for each record in Tmp_Rule_1052
	*************************************************************************/	

		Insert INTO mapTCSErrorLog
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
			UniqueName,
			UniqueValue,
			RuleNumber,
			ErrorDescription,
			Severity,
			FieldName,
			FieldValue)
		Select
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			TMP.EmployeeID,
			'EmployeeID/Product',
			RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
			@varRuleNumber,
			Replace(Replace(@varErrorMSG,'[01]MM/DD/YYYY',isnull(TMP.FILE_SpouseBirthDate,'')),'[02]MM/DD/YYYY',isnull(TMP.DW_SpouseBirthDate,'')) as ErrorMSG,
			@intSeverity,
			NULL,
			NULL
		From #Tmp_Rule_1052 TMP

	Set @varLogMsg = 'Rule 1052 - Complete: ' + cast(@@Rowcount as varchar)
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	/*************************************************************************
	Clean Up
	*************************************************************************/	
	Drop table #Tmp_Rule_1052

End Try
	
Begin Catch
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
		
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

	RaisError (@varMessage, 16, 1)

End Catch
End
Go
DBA.stageToDBO
GO