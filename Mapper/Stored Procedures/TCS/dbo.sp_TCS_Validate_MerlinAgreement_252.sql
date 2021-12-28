Create Procedure stage.sp_TCS_Validate_MerlinAgreement_252 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules against the Merlin Agreements table

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Sean Macklin 24 June 2020

History:  Jay 2021-08-04 added code to create temp coverage table to exclude records with 
			invalid Choice values in rules 1021, 1024 and 1023
		  Jay 2021-10-05 added rule 1093 as a dependency to rule 1021 and 1048 due to INC3475303
			for customer RCCH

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

EXEC dbo.sp_TCS_Validate_FMLA2 @intEmployersID,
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
		Create And Initialize addtional variables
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
		Declare @intJobDataConfigDetailID int
		
		Set @varrecordType = '03'
		Set @intTCSAuditLogID = (Select Value From  mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									And KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')

		/*****************************************************************************
		Get Cutomer Number From  Header
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number From  Header'
									
		Select @varHdrCustomerNumber = CustomerNumber
			From  DataIOTCSValidationHeader_252
		Where mapJobID = @intJobSID
			And mapErrorCode is Null

		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Check if Polciy Effective Date exists in Agreement table

		If member has a Product code that = Critical Illness (822)  or Accident (824) or Hospital (825) 
		and the Policy Effective Date and if the policy number does not exist in Agreement then remove the record and print message.

		******************************************************************************/
		Set @varLogMsg = 'Check if Polciy exists in Agreement table'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1016'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.Policy
		From  DataIOTCSValidationCoverage_252 COV
		Left Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
	---		And	Agr.Division = Cov.Division
	---		And	Agr.PEG = PolicyEligibilityGroupClass
	---		And Agr.BeginDate <= GetDate()		--- Jay 11/24/2020
	---		And Agr.EndDate >= GetDate()		--- Jay 11/24/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1015')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ERR.RuleNumber is NULL
            And Cov.Product In ('0822','0824','0825')
			And Agr.Policy Is Null

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if Product is on the Policy

		If member has a Product code that = Critical Illness (822) or Accident (824) or Hospital (825) 
		and does not match the products under that Policy Number then remove member from the record and print the message.

		******************************************************************************/
		Set @varLogMsg = 'Check if Product is on the Policy'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1014'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.Product
		From  DataIOTCSValidationCoverage_252 COV
		Left Join TCSAgreements_252 Agr				
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.Product = Cov.Product
---			And Agr.BeginDate <= GetDate()		--- Jay commented out 12/1/2020
---			And Agr.EndDate >= GetDate()		--- Jay commented out 12/1/2020
		Left Outer Join mapTCSErrorLog_252 ERR						--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1015','1016','1089')		--- End Jay
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And ERR.RuleNumber is NULL							--- Jay added 8/20/2020
            And Cov.Product In ('0822','0824','0825')
---			And Agr.Policy Is Null
			And Agr.Product is NULL

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if Division exists in Agreement table
		******************************************************************************/
		Set @varLogMsg = 'Check if Division exists in Agreement table'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		
		Set @varRuleNumber = '1017'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.Division
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Left Join TCSAgreements_252 Agr				
			On	Agr.mapJobId = Cov.mapJobId
			And Agr.Policy = Cov.Policy
			And	Agr.Division = Cov.Division
			And	Agr.Product = Cov.Product
---			And Agr.BeginDate <= GetDate()			--- Jay commented out 12/1/2020
---			And Agr.EndDate >= GetDate()			--- Jay commented out 12/1/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1015','1016','1091','1014')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And ERR.RuleNumber is NULL
            And Cov.Product In ('0822','0824','0825')
			And Agr.Division is NULL
---			And Agr.Policy Is Null

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*****************************************************************************
		Check if PEG exists in Agreement table

		If member has a Product code that = Critical Illness (822) or Accident (824) or Hospital (825) 
		and if the Policy Eligibility Group (PEG) does not exist in Agreement for that Product/policy number (POLICY NBR)/Division then remove the record and trigger the  message.

		******************************************************************************/
		Set @varLogMsg = 'Check if PEG exists in Agreement table'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1020'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.PolicyEligibilityGroupClass
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Left Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And Agr.Product = Cov.Product
			And	Agr.Division = Cov.Division
			And	Agr.PEG = PolicyEligibilityGroupClass
---			And Agr.BeginDate <= GetDate()				--- Jay commented out 12/1/2020
---			And Agr.EndDate >= GetDate()				--- Jay commented out 12/1/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1091','1015','1016','1017','1019','1014')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
            And ERR.RuleNumber is NULL
            And Cov.Product In ('0822','0824','0825')
			And Agr.PEG Is Null

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check the Choice on the file matches Plan

		For each member that has a product code of  Critical Illness (822) and Division and PEG (Class) that has a plan design that includes Flat choice (ValueType = '2431' and Value = '215437' - FLAT CHOICE)
		and the Policy Effective Date is after 12/31/2019 23:59:59, then Choice on the eligibility file must match the choice assigned to the Benefit amount selected on the plan else remove record trigger the message. 

		******************************************************************************/
		Set @varLogMsg = 'Check the Choice on the file matches Plan'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

	--- Jay added 2021-08-04
		Select T15.*
			Into #Tmp_Coverage_1021
			from DataIOTCSValidationCoverage_252 T15
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
				---And ERR.RuleNumber IN ('1017','1020','1022') - commented out and replace with below
				And ERR.RuleNumber IN ('1017','1020','1022','1093')
			Where Err.RuleNumber is NULL
				And T15.Product = '0822'	--- Jay added 0/4/2021 for RHHC testing.

--- temporary trace code
		Set @varLogMsg = @varLogMsg + ' build #Tmp_Coverage_1021 - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		Set @varLogMsg = 'Check the Choice on the file matches Plan'
--- temporary trace code


	--- End 2021-08-04 code add

		Set @varRuleNumber = '1021'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.Choice
		From #Tmp_Coverage_1021 COV
		---From  DataIOTCSValidationCoverage_252 COV Jay updated 2021-08-04 to use #Tmp table
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 2431
			And	Agr.Value = 215437
---			And Agr.BeginDate <= GetDate()			--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()			--- Jay Commented out 12/3/2020
		Left Join TCSAgreements_252 Agr2
			On	Agr2.mapJobId = Cov.mapJobId
			And	Agr2.Policy = Cov.Policy
			And	Agr2.PEG = PolicyEligibilityGroupClass
			And Agr2.Choice = COV.Choice
			And Agr2.ValueType = 1010
			And	Agr2.Value * 100 = Cast (Cov.EmployeeBenefitAmount As Int) 
---			And Agr2.BeginDate <= GetDate()			--- Jay Commented out 12/3/2020
---			And Agr2.EndDate >= GetDate()			--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			---And ERR.RuleNumber IN ('1017','1020','1022') - commented out and replace with below
			And ERR.RuleNumber IN ('1017','1020','1022','1093')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
            And ERR.RuleNumber is NULL
			And Cov.Product = '0822'
			And Agr2.Policy Is Null

		Drop Table #Tmp_Coverage_1021		--- Jay added 2021-08-04
			
		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check the Number of Plan Options match when Agreement Value is 2

		For each member , if the Product code =  I_PDT = '824', and the Division and PEG (Class) NUMBER OF PLAN OPTIONS (3416) = 2 
		and a member has a number other than 1 or 2 on the Eligibility file then remove the record and trigger the message 

		******************************************************************************/
		Set @varLogMsg = 'Check the Number of Plan Options match when Agreement Value is 2'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

	--- Jay added 2021-08-04
		Select T15.*
			Into #Tmp_Coverage_1024
			from DataIOTCSValidationCoverage_252 T15
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
				And ERR.RuleNumber IN ('1017','1018','1020','1022')
			Where Err.RuleNumber is NULL
	--- End 2021-08-04 code add

		Set @varRuleNumber = '1024'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
---			Null -- Error Field
			Cov.Choice
		From #Tmp_Coverage_1024 COV
		---From  DataIOTCSValidationCoverage_252 COV Jay updated 2021-08-04 to use #Tmp table
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.Division = Cov.Division
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3416
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1017','1018','1020','1022')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And ERR.RuleNumber is NULL
			And Cov.Product = '0824'
			And Agr.Choice = 2
			And Cov.Choice Not In (1,2)

		Drop Table #Tmp_Coverage_1024		--- Jay added 2021-08-04

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check the Number of Plan Options match when Agreement Value is 1

		For each member, if the Product code =  I_PDT = '824', and the Division and PEG (Class) NUMBER OF PLAN OPTIONS ( 3416) = 1 
		and a member has a number other than 1 on the Eligibility file then remove the record and trigger the message 

		******************************************************************************/
		Set @varLogMsg = 'Check the Number of Plan Options match when Agreement Value is 1'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

	--- Jay added 2021-08-04
		Select T15.*
			Into #Tmp_Coverage_1023
			from DataIOTCSValidationCoverage_252 T15
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
				And ERR.RuleNumber IN ('1017','1018','1020','1022','1024')
			Where Err.RuleNumber is NULL
	--- End 2021-08-04 code add

		Set @varRuleNumber = '1023'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.Choice
		From #Tmp_Coverage_1023 COV
		---From  DataIOTCSValidationCoverage_252 COV Jay updated 2021-08-04 to use #Tmp table
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.Division = Cov.Division
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3416
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Inner Join TCSAgreements_252 Agr2
			On	Agr2.mapJobId = Cov.mapJobId
			And	Agr2.Policy = Cov.Policy
			And	Agr2.Division = Cov.Division
			And	Agr2.PEG = PolicyEligibilityGroupClass
			And Agr2.ValueType = 3416
			And Agr2.Choice =2
---			And Agr2.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr2.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1017','1018','1020','1022','1024')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			AND ERR.RuleNumber is NULL
			And Cov.Product = '0824'
			And Agr.Choice = 1
			And Cov.Choice <> 1
			And Agr2.Choice is NULL

		Drop Table #Tmp_Coverage_1023		--- Jay added 2021-08-04

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if Coverage Effective Date is prior to Policy Effective Date


		If member has a Product code that = Critical Illness (822) or Accident (824) or Hospital (825) 
		and coverage eligibility group = agreement eligibility group 
		and if the Effective Date of Employee Coverage is less than the Policy Effective Date then remove record and trigger message 

		******************************************************************************/
		Set @varLogMsg = 'Check if Coverage Effective Date is prior to Policy Effective Date'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1009'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.EffectiveDateofEmployeeCoverage
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.Division = Cov.Division
			And Agr.PEG = Cov.PolicyEligibilityGroupClass
---			And Agr.BeginDate <= GetDate()					--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()					--- Jay Commented out 12/3/2020
		Left Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And (	IsDate (Cov.EffectiveDateofEmployeeCoverage) = 1 
				 And Cast (Cov.EffectiveDateofEmployeeCoverage As date) >= POLEFF.PolicyEffectiveDate)
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1004','1005','1006','1014','1019','1020')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
            AND ERR.RuleNumber IS NULL
            And Cov.Product In ('0822','0824','0825')
			And POLEFF.Policy Is Null

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee Benefit Amount Increment

		If Product = Critical Illness (822) and the Policy Effective Date is after 12/31/2019 23:59:59, 
		and PLAN DESIGN TYPE(2431) for that Policy/Division/Class has a value of Incremental (188025) 
		and the Employee Benefit Amount divided by the INCREMENT $(1037) value does not equal a whole number then remove the record and trigger the message 

		******************************************************************************/
		Set @varLogMsg = 'Check Employee Benefit Amount Increment'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1046'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.EmployeeBenefitAmount
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 2431
			And	Agr.Value = 188025
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Inner Join TCSAgreements_252 Agr2
			On	Agr2.mapJobId = Cov.mapJobId
			And	Agr2.Policy = Cov.Policy
			And	Agr2.PEG = PolicyEligibilityGroupClass
			And Agr2.ValueType = 1037
---			And Agr2.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr2.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1014','1016','1020','1044')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			And ERR.RuleNumber is NULL						--- Jay added 8/20/2020
			AND (ISNUMERIC(Cov.EmployeeBenefitAmount) = 1				---Jay added 8/20/2020
				AND Cast (Cov.EmployeeBenefitAmount / (Agr2.Value * 100) As Int) <> 
					CAST (Cov.EmployeeBenefitAmount As Decimal) / 
					CAST ((Agr2.Value * 100) As Decimal (15,2))) 

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee Benefit Amount is within the Employee Minimum Benefit Amount and the Employee Maximum Benefit Amount

		If Product = Critical Illness (822) and the Policy Effective Date is after 12/31/2019 23:59:59, 
		and PLAN DESIGN TYPE(2431) for that Policy/Division/Class has a value of Incremental (188025) 
		and the Employee Benefit Amount is not within the Employee Minimum Benefit Amount (173)value  and the Employee Maximum Benefit Amount (171) value then remove the record and trigger the message. 

		******************************************************************************/
		Set @varLogMsg = 'Check Employee Benefit Amount is within the Employee Minimum Benefit Amount and the Employee Maximum Benefit Amount'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1047'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Null -- Error Field
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 2431
			And	Agr.Value = 188025
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Inner Join TCSAgreements_252 AgrMin
			On	AgrMin.mapJobId = Cov.mapJobId
			And	AgrMin.Policy = Cov.Policy
			And	AgrMin.PEG = PolicyEligibilityGroupClass
			And AgrMin.ValueType = 171
---			And AgrMin.BeginDate <= GetDate()			--- Jay Commented out 12/3/2020
---			And AgrMin.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Inner Join TCSAgreements_252 AgrMax
			On	AgrMax.mapJobId = Cov.mapJobId
			And	AgrMax.Policy = Cov.Policy
			And	AgrMax.PEG = PolicyEligibilityGroupClass
			And AgrMax.ValueType = 173
---			And AgrMax.BeginDate <= GetDate()			--- Jay Commented out 12/3/2020
---			And AgrMax.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1014','1016','1020','1044','1046')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			And ERR.RuleNumber is NULL						--- Jay added 8/20/2020
			AND (ISNUMERIC(Cov.EmployeeBenefitAmount) = 1				---Jay added 8/20/2020
				And Cast (Cov.EmployeeBenefitAmount As Int) >= AgrMin.Value * 100
				And Cast (Cov.EmployeeBenefitAmount As Int) <= AgrMax.Value * 100) 

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee Benefit Amount for Flat Choice

		If Product = Critical Illness (822) and the Policy Effective Date is after 12/31/2019 23:59:59, 
		and PLAN DESIGN TYPE(2431) for that Policy/Division/Class has a value of Flat Choice (215437) 
		and the Employee Benefit Amount does not = ANY of the EMPLOYEE FLAT BENEFIT AMOUNT (1010) values then remove the record and trigger the message  

		******************************************************************************/
		Set @varLogMsg = 'Check Employee Benefit Amount for Flat Choice'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

	--- Jay added 2021-10-06
		Select T15.*
			Into #Tmp_Coverage_1048
			from DataIOTCSValidationCoverage_252 T15
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.UniqueValue = RTRIM(T15.EmployeeID) + '/' + Product
				And ERR.RuleNumber IN ('1014','1016','1020','1021','1022','1023','1024','1044','1093')
			Where Err.RuleNumber is NULL
				And T15.Product = '0822'
	--- End 2021-10-06 code add

		Set @varRuleNumber = '1048'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.EmployeeBenefitAmount
		---From  DataIOTCSValidationCoverage_252 COV
		From  #Tmp_Coverage_1048 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 2431
			And	Agr.Value = 215437
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Join TCSAgreements_252 Agr2
			On	Agr2.mapJobId = Cov.mapJobId
			And	Agr2.Policy = Cov.Policy
			And	Agr2.PEG = PolicyEligibilityGroupClass
			And Agr2.ValueType = 1010
			And	Agr2.Value * 100 = Cast (Cov.EmployeeBenefitAmount As Int) 
---			And Agr2.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr2.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
---				Commented out by Jay 2021-10-06
---		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
---			On ERR.mapJobID = @intJobsID					
---			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
---			And ERR.RuleNumber IN ('1014','1016','1020','1021','1022','1023','1024','1044')	--- End Jay add
---				End of commented out code 2021-10-06
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			---And ERR.RuleNumber is NULL Commented out 2021-10-06 by Jay
			And Agr2.Product Is Null

		Drop Table #Tmp_Coverage_1048		--- Jay added 2021-08-04

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check EE Tobacco use

		If Product = Critical Illness (822) and the INITIAL EMPLOYEE PREMIUM BASIS (1329) has a value of Step No Tobacco/Tobacco(39562) or Tobacco/Non-Tobacco(226074) 
		and the Policy Effective Date is after 1/1/2020 and EE Tobacco use does not have a value Y or N then remove record and trigger message  

		******************************************************************************/
		Set @varLogMsg = 'Check EE Tobacco use'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1049'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Demo.EmployeeTobaccoUse
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join DataIOTCSValidationDemo_252 Demo
			On	Demo.mapJobId=  Cov.mapJobId
			And Demo.EmployeeID = COV.EmployeeID
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 1329
			And	Agr.Value In (39562,226074)
		---- Testing on 2/26/2021 enabling this check for Mitchell
			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1014','1016','1020')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			And ERR.RuleNumber is NULL
			And IsNull (Demo.EmployeeTobaccoUse,'') Not In ('N','Y')

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Spouse Date of Birth

		If Product = Critical Illness (822) and if the CI Spouse Indicator has a value of Y 
		and the RATE STRUCTURE TYPE(3669) has a value=  Issue Age (225650)  
		and the Spouse DOB does not have a valid value remove record and trigger message  

		******************************************************************************/
		Set @varLogMsg = 'Check Spouse Date of Birth'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1027'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Demo.SpouseDateofBirth
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join DataIOTCSValidationDemo_252 Demo
			On	Demo.mapJobId=  Cov.mapJobId
			And Demo.EmployeeID = COV.EmployeeID
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3669
			And	Agr.Value = 225650
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			AND COV.SpouseIndicator = 'Y'			--- Jay added 7/28/2020
			And IsNull (Demo.SpouseDateofBirth,'') = ''

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Spouse Effective Date

		If Product = Critical Illness (822) and if the CI Spouse Indicator has a value of Y 
		and the RATE STRUCTURE TYPE(3669) has a value=  Issue Age (225650)  
		and the Spouse Effective Date does not have a valid value remove record and trigger message  

		******************************************************************************/
		Set @varLogMsg = 'Check Spouse Effective Date'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1027b'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.SpouseEffectiveDateofCoverage
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3669
			And	Agr.Value = 225650
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			AND Cov.SpouseIndicator = 'Y'			--- Jay added 7/28/2020
			And IsNull (Cov.SpouseEffectiveDateofCoverage,'') = ''

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if Spouse DOB is blank and Spouse Effective Date is not blank

		If the member has a Product code = Critical Illness (822)  
		and the RATE STRUCTURE TYPE(3669) has a value=  Issue Age (225650) and Spouse Effective Date has a value 
		and the Spouse DOB does not have a value then remove record and trigger the message.

		******************************************************************************/

		Set @varLogMsg = 'Check if Spouse DOB is blank and Spouse Effective Date is not blank'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1030'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Demo.SpouseDateofBirth
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join DataIOTCSValidationDemo_252 Demo
			On	Demo.mapJobId=  Cov.mapJobId
			And Demo.EmployeeID = COV.EmployeeID
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3669
			And	Agr.Value = 225650
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1027','1029','1032','1035W')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And ERR.RuleNumber is NULL
			And Cov.Product = '0822'
---			AND Cov.SpouseIndicator = 'Y'			--- Jay added 7/28/2020
			And IsNull (Cov.SpouseEffectiveDateofCoverage,'') <> ''
			And IsNull (Demo.SpouseDateofBirth,'') = ''

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if Spouse Age between 16 and 99

		If the member has a Product code = Critical Illness (822) 
		and the RATE STRUCTURE TYPE(3669) has a value=  Issue Age (225650) then Calculate the Spouse Age by using Spouse Effective Date less Spouse DOB, 
		if the results of the Spouse Age is less than 16 years or greater than 99 years then remove the record and trigger the message 

		******************************************************************************/
		Set @varLogMsg = 'Check if Spouse Age between 16 and 99'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1031'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			DateDiff (yy,Demo.SpouseDateofBirth, Cov.SpouseEffectiveDateofCoverage)
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join DataIOTCSValidationDemo_252 Demo
			On	Demo.mapJobId=  Cov.mapJobId
			And Demo.EmployeeID = COV.EmployeeID
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 3669
			And	Agr.Value = 225650
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 7/29/2020
			On ERR.mapJobID = @intJobsID					
			And ERR.UniqueValue = RTRIM(COV.EmployeeID)
			And ERR.RuleNumber IN ('1029', '1030', '1032')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
            And Cov.Product = '0822'
			And ERR.RuleNumber is NULL						--- Jay added 7/29/2020
			AND Demo.SpouseDateofBirth != ''				--- Jay added 7/29/2020
			And Cov.SpouseEffectiveDateofCoverage != Replicate(' ',10)	--- Jay added 12/14/2020
			AND (ISDATE(Demo.SpouseDateofBirth) = 1			--- Jay added 8/20/2020
				And Not DateDiff (yy,Demo.SpouseDateofBirth, Cov.SpouseEffectiveDateofCoverage) 
						BETWEEN 16 And 99)

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee Benefit Amount

		If Product = Critical Illness (822) and the Policy Effective Date is after 12/31/2019 23:59:59,  
		and PLAN DESIGN TYPE(2431) for that Policy/Division/Class has a value of Flat (190758) 
		and the Employee Benefit Amount does not = the EMPLOYEE FLAT BENEFIT AMOUNT (1010) value then remove the record and trigger the message. 

		******************************************************************************/
		Set @varLogMsg = 'Check Employee Benefit Amount'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1045'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.EmployeeBenefitAmount
		From  DataIOTCSValidationCoverage_252 COV
		Inner Join TCSAgreementPolicyEffectiveDates_252 POLEFF
			On	POLEFF.mapJobId = Cov.mapJobId
			And	POLEFF.Policy = Cov.Policy
			And POLEFF.PolicyEffectiveDate >= Cast ('2020-01-01' As DateTime)
		Inner Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			And Agr.ValueType = 2431
			And	Agr.Value = 190758
---			And Agr.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Inner Join TCSAgreements_252 Agr2
			On	Agr2.mapJobId = Cov.mapJobId
			And	Agr2.Policy = Cov.Policy
			And	Agr2.PEG = PolicyEligibilityGroupClass
			And Agr2.ValueType = 1010
---			And Agr2.BeginDate <= GetDate()				--- Jay Commented out 12/3/2020
---			And Agr2.EndDate >= GetDate()				--- Jay Commented out 12/3/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1014', '1015', '1016', '1017', '1018', '1019', '1020'
									, '1021', '1022', '1023', '1024','1044')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
			And Cov.Product = '0822'
			And ERR.RuleNumber is NULL						--- Jay added 8/20/2020
---			And Cast (Cov.EmployeeBenefitAmount As Int) <> Agr2.Value	---Jay 8/20/2020
			AND (ISNUMERIC(Cov.EmployeeBenefitAmount) = 1				---Jay added 8/20/2020
				AND CAST(Cov.EmployeeBenefitAmount As Int) <> Agr2.Value * 100) ---Jay added 8/20/2020

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if SP Effective Date field is not blank when Spouse Coverage is not on the policy

		If Product = Critical Illness (822) or Accident (824) or Hospital (825) and there is a date in the SP Effective Date field 
		but Spouse Coverage is not on the policy then remove the record and trigger the message.

		******************************************************************************/
		Set @varLogMsg = 'Check if SP Effective Date field is not blank when Spouse Coverage is not on the policy'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1139'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.SpouseEffectiveDateofCoverage
		From  DataIOTCSValidationCoverage_252 COV
		Left Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			---And Agr.ValueType = 2431
			AND Agr.ValueType = 2877 ---8/5/2020 Jay updated
			And Agr.Value In (172998,167927)
---			And Agr.BeginDate <= GetDate()			--- Jay commented out 12/2/2020
---			And Agr.EndDate >= GetDate()			--- Jay commented out 12/2/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1016','1032','1033','1034','1035','1108','1114')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
            And Cov.Product In ('0822','0824','0825')
			And ERR.RuleNumber is NULL
			And Agr.Product Is Null
			And IsNull (Cov.SpouseEffectiveDateofCoverage,'') <> ''

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if SP Indicator field is not blank when Spouse Coverage is not on the policy

		If Product = Critical Illness (822) or Accident (824) or Hospital (825) and there is a date in the SP Effective Date field 
		but Spouse Coverage is not on the policy then remove the record and trigger the message.

		******************************************************************************/
		Set @varLogMsg = 'Check if SP Indicator field is not blank when Spouse Coverage is not on the policy'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1141'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Cov.SpouseIndicator
		From  DataIOTCSValidationCoverage_252 COV
		Left Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And	Agr.PEG = PolicyEligibilityGroupClass
			AND Agr.ValueType = 2877
			And Agr.Value In (172998,167927)
---			And Agr.BeginDate <= GetDate()				--- Jay commented out 12/2/2020
---			And Agr.EndDate >= GetDate()				--- Jay commented out 12/2/2020
		Left Outer Join mapTCSErrorLog_252 ERR
			On ERR.mapJobID = @intJobsID
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1016','1027','1027b','1038')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
            And Cov.Product In ('0822','0824','0825')
			And ERR.RuleNumber is NULL
			And Agr.Product Is Null
			And Cov.SpouseIndicator = 'Y'

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check if CH Effective Date field is not blank when Child Coverage is not on the policy

		If Product = Accident (824) or Hospital (825) there is a date in the CH Effective Date field then but Child Coverage is not on the policy then remove the record and trigger the message.

		******************************************************************************/
		Set @varLogMsg = 'Check if CH Effective Date field is not blank when Child Coverage is not on the policy'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		Set @varRuleNumber = '1140'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		From  mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_252 (
			mapAuditLogID,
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
		Select Distinct
			@intTCSAuditLogID,
			@intJobsID,
			@varRecordType,
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			Null -- Error Field
		From  DataIOTCSValidationCoverage_252 COV
		Left Join TCSAgreements_252 Agr
			On	Agr.mapJobId = Cov.mapJobId
			And	Agr.Policy = Cov.Policy
			And Agr.Product = Cov.Product
			And	Agr.PEG = PolicyEligibilityGroupClass
			---And Agr.ValueType = 2431
			AND Agr.ValueType = 2877 ---8/18/2020 Jay updated
			And Agr.Value In (167926,167927)
---			And Agr.BeginDate <= GetDate()					--- Jay commented out 12/2/2020
---			And Agr.EndDate >= GetDate()					--- Jay commented out 12/2/2020
		Left Outer Join mapTCSErrorLog_252 ERR					--- Jay added 8/20/2020
			On ERR.mapJobID = @intJobsID					
			AND ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
			And ERR.RuleNumber IN ('1020','1038','1039','1040','1041','1109','1116')	--- End Jay add
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is Null
            And Cov.Product In ('0824','0825')
			And ERR.RuleNumber is NULL
			And Agr.Product Is Null
			And IsNull (Cov.ChildEffectiveDateofCoverage,'') <> ''

		Set @varLogMsg = @varLogMsg + ' - Complete' + ' (' + Cast (@@RowCount As VarChar(10)) + ')'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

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
		Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch

End

GO



Exec dba.stagetodbo
go