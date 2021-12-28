CREATE PROCEDURE stage.sp_EditCheck_BAFF	
		(
				@intEmployersID 	AS int,
				@intJobsID 			AS int
		)

AS
/******************************************************************
Purpose :	This Proc will standard Inbound checks for the BAFF File format (All versions)

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	06/04/2002		HTB		CREATED
			
History :	10/31/2002		HTB		MODIFIED
													Remmed out EXEC sp_ec_Null_CoverageLevel_ProductType
			09/15/2003		TNB		MODIFIED
									Added edit check for NextYearSalaries.PayCycleID
			04/28/2004		TNB		MODIFIED
									Added edit check for DC CoverageBeginDate and CoverageChangeDate
			07/09/2004		TNB		MODIFIED
									Added FAST_FORWARD to cursor creation
			09/21/2004		TNB		Removed sp_ec_dup_productsid_emp for BAFFInPendingEmployeeCoverage
			01/05/2005		TNB		Added distinct to select clause
			01/24/2005		TNB		Added sp_ec_Future_Termination_Date
			02/02/2005		TNB		Added DataInBAFFPremiumPayment
			03/16/2005		TNB		Added sp_ec_UserName to check for new username
			04/04/2005		TNB		Added sp_ec_BCP_Percentage to check Percentage for Beneficiary 
									Coverage Percents
			8/2/2005		Jason Carden	
							Modified TD#4000: Added domestic partner and gender logic SP(s) within 'BAFFInDependents' section.
							sp_ec_DomesticPartnerFlagCheck			
							sp_ec_DepRelIDtoGenderCheck			
							sp_ec_EmpToSpouseGenderCheck		

			08/02/2005		TNB		Added edit checks code for DataInBAFFEOIImport
			08/03/2005		RWC		Added edit checks for EC Dates ProductStartDate, CarrierStartDate, CoverageBeginDate
									CoverageChangeDate and CoverageCostChangeDate per TD #4460
			8/12/2005		Jason Carden	
							Modified TD#4000: Added domestic partner and gender logic SP within 'BAFFInDependents' section.
							sp_ec_DomesticPartnerFlag_GenderCheck			
			8/15/2005		Jason Carden	
							Modified TD#4268: Added edit check sp_ec_codecheck_Mandatory_OrgField
			9/14/2005		Richard Collins
							Per TD #162 (BAEDI) added edit check for Leave of Absence status without LOA date.
			10/27/2005		Jason Carden	
							Modified TD#315: Removed stored procedure sp_ec_EmpToSpouseGenderCheck		
			01/23/2006		Thuy BUI	TD #995, sp_ec_DependentCheckFlag

			05/12/2006		Modified per TD #1346 and ITG #37427
							Added edit check to dependents for Invalid RelationID - sp_ec_DependentRelation_Coverage

			05/31/2006		Modified per TD #922 
							* Added DP Logging steps and Error trapping.
							* Replaced Cursors 
							
			08/15/2006		Modified per TD #1543
							* New Edit check to error Employee when no Salary Info 
							  is sent on the feed. - sp_ec_SalaryMissing
							 
			01/26/2007		Modified per TD #2104 and ITG #46912
							* 	Added Registry key to specify OrgField Range to edit check
								in support of SOM H01
								
			06/25/2007		Bobby Viall - Modified per TD #2351 (BAEDI)
							* Added Registry key to check to determine if email address is present.
								
			08/23/2007		Richard Collins	- TD #2473 (BAEDI) and ITG #60402
							* New BP Edit checks
								
			10/03/2007		Bobby Viall	- Modified per TD #2519 (BAEDI) and ITG #65435
							* New EC OptOut Cost edit checks -- COMMENTED OUT DURING TESTING ON 2573
							
			11/08/2007		Richard W Collins
							TD #2573 (BAEDI) and ITG #67960
							* New EC for invalid string in field (PCPName1 or 2 have comma)
							
			01/11/2008		Gopala			TD #2792
							If Registry Key = IgnoreUserNameEditForTerms, perform edit using
							sp_ec_UserName_Terminations.
							
			01/18/2008		Richard W Collins	
							TD #2821 (BAEDI) and ITG #70869
							Added Logic at the end of this stored procedure 
							to flag all errors in the following tables:
							
							DataInBAFFEmployees
							ArchiveDataInBAFFEmployees
							ArchiveDataInBAFFEmployeesHistory
							
							This will create a change record when errored records are corrected
							on subsequent files to allow them to process.
						
			06/20/2008		Gopala
							TD #2894
							Added New SPs sp_ec_DE_Campus_Edits, sp_ec_DE_EmployerKey_Edits to Edit check DE records in Campus
						
			
Notes:		

Sample:

DECLARE @intEmployersID 		int
DECLARE @intJobsID				int
	

SET 	@intEmployersID 	= xx
SET 	@intJobsID 			= xxx
	

EXEC [sp_EditCheck_BAFF]	@intEmployersID, @intJobsID,
*******************************************************************/

SET NOCOUNT ON 

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @intRecordCount 		int
DECLARE @intTotalRecords 		int

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 	$		
	SET 	@intJobsID 			= 	$	
*/

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT



SET @varStoredProc = 'sp_EditCheck_BAFF'



/*******************************************************************************************

					BAFFInEmployees
		
********************************************************************************************/
SET @vcTableName = 'BAFFInEmployees'





/*************************************************************************
	Field Rules for BAFFInEmployees - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for BAFFInEmployees 
*************************************************************************/
SET @varLogMsg = 'BAFFInEmployees Edit Checks'

EXEC sp_ec_codecheck_EmployersLocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'
EXEC sp_ec_codecheck_ClassID 				@intEmployersID, @intJobsID, @vcTableName, 'ClassID'
EXEC sp_ec_codecheck_PersonStatusID			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_ec_codecheck_PayCycleID				@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'
EXEC sp_ec_codecheck_GenderID				@intEmployersID, @intJobsID, @vcTableName, 'GenderID'
EXEC sp_ec_codecheck_MaritalStatusID		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'

DECLARE @varOrgFieldStart as varchar
DECLARE @varOrgFieldEnd as varchar

DECLARE @intOrgFieldStart as int
DECLARE @intOrgFieldEnd as int

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EC_OrgFieldStart', @varOrgFieldStart OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EC_OrgFieldEnd', @varOrgFieldEnd OUTPUT

-- TD #2104
IF(ISNULL(@varOrgFieldStart,'') != '' AND ISNULL(@varOrgFieldEnd,'') != '')
	BEGIN
		SET @intOrgFieldStart = Cast(@varOrgFieldStart as int)
		SET @intOrgFieldEnd = Cast(@intOrgFieldEnd as int)
		
		EXEC sp_ec_codecheck_OrgFields 				@intEmployersID, @intJobsID, @intOrgFieldStart, @intOrgFieldEnd, @vcTableName
		EXEC sp_ec_codecheck_Mandatory_OrgField		@intEmployersID, @intJobsID, @intOrgFieldStart, @intOrgFieldEnd, @vcTableName
	END
ELSE
	BEGIN
		EXEC sp_ec_codecheck_OrgFields 				@intEmployersID, @intJobsID, 1, 9, @vcTableName
		EXEC sp_ec_codecheck_Mandatory_OrgField		@intEmployersID, @intJobsID, 1, 9, @vcTableName
	END
	
EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'
EXEC sp_ec_zip		 						@intJobsID, @vcTableName, 'Zip'
EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

-- TD #2351
DECLARE @varEC_Null_EMail VARCHAR 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EC_Null_EMail', @varEC_Null_EMail OUTPUT
SET @varEC_Null_EMail = IsNull(@varEC_Null_EMail, 0) 
IF @varEC_Null_EMail = '1' 
BEGIN
	EXEC sp_ec_Null_Email 						@intJobsID, @vcTableName, 'Email'
END

EXEC sp_ec_terminationdate 					@intJobsID, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_rehiredate 						@intJobsID, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate 					@intJobsID, @vcTableName, 'RetirementDate'
--EXEC sp_ec_leaveofabsencedate 				@intJobsID, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate 						@intJobsID, @vcTableName, 'DeathDate'

-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'Fax'

-- Illogical Date Condition
--EXEC sp_ec_IllogicalDateCondition_DOB_HireDate			@intJobsID, @vcTableName, 'DateOfBirth', 		'HireDate'
--EXEC sp_ec_IllogicalDateCondition_HireDate_ClassDate	@intJobsID, @vcTableName, 'HireDate', 			'ClassDate'
--EXEC sp_ec_IllogicalDateCondition_HireDate_TermDate		@intJobsID, @vcTableName, 'HireDate', 			'TerminationDate'
--EXEC sp_ec_IllogicalDateCondition_HireDate_RetireDate	@intJobsID, @vcTableName, 'HireDate', 			'RetirementDate'
--EXEC sp_ec_IllogicalDateCondition_HireDate_LOADate		@intJobsID, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'
--EXEC sp_ec_IllogicalDateCondition_HireDate_DeathDate	@intJobsID, @vcTableName, 'HireDate', 			'DeathDate'
--EXEC sp_ec_IllogicalDateCondition_LOADate_TermDate		@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'TerminationDate'
--EXEC sp_ec_IllogicalDateCondition_LOADate_DeathDate		@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'DeathDate'
--EXEC sp_ec_IllogicalDateCondition_LOADate_RetireDate 	@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'RetirementDate'
--EXEC sp_ec_IllogicalDateCondition_LOADate_LOARetDate 	@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition_RetireDate_DeathDate 	@intJobsID, @vcTableName, 'RetirementDate',	 	'DeathDate'

-- Status change
EXEC sp_br_status_changed_to_active 		@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death 			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'


-- EXEC sp_ec_Future_Termination_Date			@intEmployersID, @intJobsID, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_UserName							@intEmployersID, @intJobsID, @vcTableName

-- TD #2972
DECLARE @varEC_Null_UserName VARCHAR 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'IgnoreUserNameEditForTerms', @varEC_Null_UserName OUTPUT
SET @varEC_Null_UserName = IsNull(@varEC_Null_UserName, 0) 
IF @varEC_Null_UserName = '1'
	EXEC sp_ec_UserName_Terminations			@intEmployersID, @intJobsID, @vcTableName
ELSE
	EXEC sp_ec_UserName							@intEmployersID, @intJobsID, @vcTableName


-- Leave of Absence Status without LOA Date 
--EXEC sp_ec_LOA_LOADate 						@intJobsID, @vcTableName

-- Salary Records missing TD #1543
EXEC sp_ec_SalaryMissing					@intJobsID, @vcTableName



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					DataInBAFFEmployeeAdditionalInformation
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFEmployeeAdditionalInformation'





/*************************************************************************
	Field Rules for DataInBAFFEmployeeAdditionalInformation - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


/*************************************************************************
	Edit Checks for DataInBAFFEmployeeAdditionalInformation 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFEmployeeAdditionalInformation Edit Checks'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_Employee_Mailing_Address 		@intJobsID, @vcTableName




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					DataInBAFFSalaryIllustration
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFSalaryIllustration'




/*************************************************************************
	Field Rules for DataInBAFFSalaryIllustration - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for DataInBAFFSalaryIllustration 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFSalaryIllustration Edit Checks'


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					DataInBAFFCOBCoverage
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFCOBCoverage'




/*************************************************************************
	Field Rules for DataInBAFFCOBCoverage - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for DataInBAFFCOBCoverage 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFCOBCoverage Edit Checks'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



/*******************************************************************************************

					DataInBAFFCOBCoverageAssignment
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFCOBCoverageAssignment'



/*************************************************************************
	Field Rules for DataInBAFFCOBCoverageAssignment - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


/*************************************************************************
	Edit Checks for DataInBAFFCOBCoverage 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFCOBCoverageAssignment Edit Checks'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



/*******************************************************************************************

					BAFFInEmployeeCoverage
		
********************************************************************************************/
SET @vcTableName = 'BAFFInEmployeeCoverage'



/*************************************************************************
	Field Rules for BAFFInEmployeeCoverage - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


/*************************************************************************
	Edit Checks for BAFFInEmployeeCoverage 
*************************************************************************/
SET @varLogMsg = 'BAFFInEmployeeCoverage Edit Checks'

EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'
EXEC sp_ec_codecheck_OptionsID 				@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'
EXEC sp_ec_codecheck_eeCoverageLevelsID		@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

-- TD #4460
EXEC sp_ec_IllogicalDateCondition_ProdStartDate_CarrierStartDate			@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_ProdStartDate_CoverageBeginDate			@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_ProdStartDate_CoverageCostChangeDate 		@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_CarrierStartDate_CoverageBeginDate		@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_CarrierStartDate_CoverageCostChangeDate	@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_CoverageBeginDate_CoverageCostChangeDate	@intJobsID, @vcTableName
EXEC sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate	@intJobsID, @vcTableName

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'


EXEC sp_ec_MonthlyCost 						@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_FSA_GoalAmount 					@intEmployersID, @intJobsID, @vcTableName

EXEC sp_ec_NotNull_CoverageLevel_ProductType @intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'
EXEC sp_ec_Null_CoverageLevel_OptOut 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'


EXEC [dbo].[sp_ec_Invalid_Cost_Value_Sent]	@intJobsID 			= @intJobsID,
											@varTableName 		= @vcTableName,
											@varErrorType 		= Null,
											@intInternalReview 	= Null,
											@intExternalReview 	= Null,
											@intPrintOnly		= 0


EXEC [dbo].[sp_ec_DependentCheckFlag]		@intEmployersID		=	@intEmployersID,
											@intJobsID 			= 	@intJobsID,
											@vcTableName 		= 	@vcTableName,
											@varErrorType 		= 	Null,
											@intInternalReview 	= 	Null,
											@intExternalReview 	= 	Null,
											@intPrintOnly		= 	0

-- TD #2519
--EXEC sp_ec_EC_OptOut_Cost					@intJobsID, @vcTableName


-- TD #2573
EXEC sp_ec_Invalid_ChrString_In_Field		@intEmployersID		=	@intEmployersID,
											@intJobsID 			= 	@intJobsID,
											@vcTableName 		= 	@vcTableName,
											@vcFieldName		=	'PCPName1',
											@vcInvalid			=	',',
											@vcReplace			=	'',
											@intReplace			=	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					BAFFInPendingEmployeeCoverage
		
********************************************************************************************/
SET @vcTableName = 'BAFFInPendingEmployeeCoverage'



/*************************************************************************
	Field Rules for BAFFInPendingEmployeeCoverage - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for BAFFInPendingEmployeeCoverage 
*************************************************************************/
SET @varLogMsg = 'BAFFInPendingEmployeeCoverage Edit Checks'

EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'

EXEC sp_ec_codecheck_OptionsID				@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'
EXEC sp_ec_codecheck_eeCoverageLevelsID		@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_MonthlyCost 						@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_FSA_GoalAmount 					@intEmployersID, @intJobsID, @vcTableName

EXEC sp_ec_Null_CoverageLevel_ProductType 	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_NotNull_CoverageLevel_ProductType @intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'
EXEC sp_ec_Null_CoverageLevel_OptOut 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'

EXEC [dbo].[sp_ec_Invalid_Cost_Value_Sent]	@intJobsID 			= @intJobsID,
											@varTableName 		= @vcTableName,
											@varErrorType 		= Null,
											@intInternalReview 	= Null,
											@intExternalReview 	= Null,
											@intPrintOnly		= 0


EXEC [dbo].[sp_ec_DependentCheckFlag]		@intEmployersID		=	@intEmployersID,
											@intJobsID 			= 	@intJobsID,
											@vcTableName 		= 	@vcTableName,
											@varErrorType 		= 	Null,
											@intInternalReview 	= 	Null,
											@intExternalReview 	= 	Null,
											@intPrintOnly		= 	0




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



/*******************************************************************************************

					BAFFInDependents
		
********************************************************************************************/
SET @vcTableName = 'BAFFInDependents'

/*************************************************************************
	Field Rules for BAFFInDependents - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for BAFFInDependents 
*************************************************************************/
SET @varLogMsg = 'BAFFInDependents Edit Checks'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_dep_ssn 						@intJobsID, @vcTableName, 'EmployeeSSN', 'SSN'

EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'
EXEC sp_ec_zip		 						@intJobsID, @vcTableName, 'Zip'
EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

EXEC sp_ec_dependentfirstname 				@intJobsID, @vcTableName
EXEC sp_ec_dependentgender 					@intJobsID, @vcTableName
EXEC sp_ec_dependentdob 					@intJobsID, @vcTableName
EXEC sp_ec_dependentaddress 				@intJobsID, @vcTableName
EXEC sp_ec_deprelationid 					@intJobsID, @vcTableName
EXEC sp_ec_MoreThanOneSpouse				@intEmployersID, @intJobsID, @vcTableName, 'EmployeeSSN'

EXEC sp_ec_codecheck_GenderID				@intEmployersID, @intJobsID, @vcTableName, 'Gender'
EXEC sp_ec_codecheck_MaritalStatusID		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'
EXEC sp_ec_codecheck_DependentRelationID	@intEmployersID, @intJobsID, @vcTableName, 'DependentRelationID'
EXEC sp_ec_codecheck_DependentStatusID		@intEmployersID, @intJobsID, @vcTableName, 'DependentStatusID'

EXEC sp_ec_DomesticPartnerFlagCheck			@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_DomesticPartnerFlag_GenderCheck	@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_DepRelIDtoGenderCheck			@intEmployersID, @intJobsID, @vcTableName

/***********************
	Removed per TD# 315
EXEC sp_ec_EmpToSpouseGenderCheck			@intEmployersID, @intJobsID, @vcTableName
***********************/
-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'

-- TD #1346
EXEC sp_ec_DependentRelation_Coverage @intJobsID, @vcTableName

-- GG - TD #2894 -- Edit checks for Valid ExternalKey for H01 loads.

DECLARE @varDC_EditChecks VARCHAR 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EditChecksforDependents', @varDC_EditChecks OUTPUT
SET @varDC_EditChecks = IsNull(@varDC_EditChecks, 0) 
IF @varDC_EditChecks = '1'
BEGIN
	EXEC sp_ec_DE_EmployerKey_Edits				@intEmployersID, @intJobsID, 'BAFFInDependents', 'DependentsID'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DE_EmployerKey_Edits', 1, -1, @@ERROR

	EXEC sp_ec_DE_Campus_Edits					@intEmployersID, @intJobsID, 'BAFFInDependents', 'PersonsCampus','DependentsCampus', 'DependentsID'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DE_Campus_Edits', 1, -1, @@ERROR
END
-- GG


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					DataInBAFFDependentAdditionalInformation
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFDependentAdditionalInformation'

/*************************************************************************
	Field Rules for DataInBAFFDependentAdditionalInformation - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for DataInBAFFDependentAdditionalInformation 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFDependentAdditionalInformation Edit Checks'

EXEC sp_ec_Dependent_Mailing_Address 		@intJobsID, @vcTableName





IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					BAFFInDependentCoverage
		
********************************************************************************************/
SET @vcTableName = 'BAFFInDependentCoverage'




/*************************************************************************
	Field Rules for BAFFInDependentCoverage - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


/*************************************************************************
	Edit Checks for BAFFInDependentCoverage 
*************************************************************************/
SET @varLogMsg = 'BAFFInDependentCoverage Edit Checks'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

SET @varLogMsg = 'sp_ec_codecheck_ProductsID'
EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

SET @varLogMsg = 'sp_ec_dup_productsid_dep'
EXEC sp_ec_dup_productsid_dep 				@intJobsID, @vcTableName, 'DependentsID', 'ProductsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
-- Illogical Date Condition
SET @varLogMsg = 'sp_ec_IllogicalDateCondition_BegDate_ChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
SET @varLogMsg = 'sp_ec_IllogicalDateCondition_BegDate_EndDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
SET @varLogMsg = 'sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate'
EXEC sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate	@intJobsID, 'BAFFInDependents', @vcTableName, 'DateOfBirth', 'CoverageBeginDate'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	

-- TD #3359 Added registry key to Bypass edit checks for DC CoverageBeginDate and DC CoverageChangeDate
DECLARE @varDC_CoverageDateBypass VARCHAR 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'BypassDCCoverageDateEdits', @varDC_CoverageDateBypass OUTPUT
SET @varDC_CoverageDateBypass = IsNull(@varDC_CoverageDateBypass, '0') 
IF @varDC_CoverageDateBypass = '0' 
BEGIN

		SET @varLogMsg = 'sp_ec_IllogicalDateCondition_EC_DC_CoverageBeginDate'
		EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageBeginDate]	
			@intJobsId 			= @intJobsID,
			@varTableName 		= @vcTableName,
			@varDateFieldName 	= 'CoverageBeginDate'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

		SET @varLogMsg = 'sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate'
		EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate]	
			@intJobsId 			= @intJobsID,
			@varTableName 		= @vcTableName,
			@varDateFieldName 	= 'CoverageChangeDate'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
END

/*
SET @varLogMsg = 'sp_ec_IllogicalDateCondition_EC_DC_CoverageBeginDate'
EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageBeginDate]	
	@intJobsId 			= @intJobsID,
	@varTableName 		= @vcTableName,
	@varDateFieldName 	= 'CoverageBeginDate'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

SET @varLogMsg = 'sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate'
EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate]	
	@intJobsId 			= @intJobsID,
	@varTableName 		= @vcTableName,
	@varDateFieldName 	= 'CoverageChangeDate'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
*/

SET @varLogMsg = 'sp_br_Init_HasCOB'
EXEC sp_br_Init_HasCOB 						@intEmployersID, @intJobsID, @vcTableName, 'HasCOB', '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
SET @varLogMsg = 'sp_ec_dep_option'
EXEC sp_ec_dep_option 						@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
SET @varLogMsg = 'sp_ec_dep_product'
EXEC sp_ec_dep_product 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
	
	
SET @varLogMsg = 'sp_ec_Non_Dependent_Product'
EXEC sp_ec_Non_Dependent_Product			@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 



 
SET @varLogMsg = 'BAFFInDependentCoverage Edit Checks End'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/*******************************************************************************************

					BAFFInBeneficiaryPercentage
		
********************************************************************************************/
SET @vcTableName = 'BAFFInBeneficiaryPercentage'



/*************************************************************************
	Field Rules for BAFFInBeneficiaryPercentage - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


/*************************************************************************
	Edit Checks for BAFFInBeneficiaryPercentage 
*************************************************************************/
SET @varLogMsg = 'BAFFInBeneficiaryPercentage Edit Checks'

-- TD #3359 Added registry key to Bypass edit checks for DC CoverageBeginDate and DC CoverageChangeDate
DECLARE @varBPBypassEdits VARCHAR 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'BypassBPEdits', @varBPBypassEdits OUTPUT
SET @varBPBypassEdits = IsNull(@varBPBypassEdits, '0') 
IF @varBPBypassEdits = '0' 
BEGIN

		EXEC sp_ec_beneficiary_coverage_percents	@intEmployersID, @intJobsID, @vcTableName, 'DependentsID'
		EXEC sp_ec_BCP_Percentage					@intEmployersID, @intJobsID, @vcTableName

END

--TD #2473
-- ProductsID must be configured
EXEC sp_ec_bp_ProductsID					@intJobsID, @vcTableName

-- OptionsID passed must be configured for the given ProductsID
EXEC sp_ec_bp_OptionsID					@intJobsID, @vcTableName

-- IsPrimary is 0, 1, or 2
EXEC sp_ec_bp_IsPrimary					@intJobsID, @vcTableName

-- ProductsID in EC
EXEC sp_ec_bp_ProductsID_in_EC			@intJobsID, @vcTableName

-- OptionsID in EC
EXEC sp_ec_bp_OptionsID_in_EC			@intJobsID, @vcTableName

-- OptionsID in BP is not Opt-Out
EXEC sp_ec_bp_OptionsID_OptOut			@intJobsID, @vcTableName

-- DependentsID in BP exists in a DE record
EXEC sp_ec_bp_DependentsID				@intJobsID, @vcTableName

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*******************************************************************************************

					DataInBAFFNextYearSalaries
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFNextYearSalaries'



/*************************************************************************
	Field Rules for DataInBAFFNextYearSalaries - including DPM Logging
*************************************************************************/
SET @varLogMsg = 'DataInBAFFNextYearSalaries Edit Checks'

EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_codecheck_NextYearPayCycleID		@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*******************************************************************************************

					DataInBAFFPremiumPayment
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFPremiumPayment'

/*************************************************************************
	Field Rules for DataInBAFFPremiumPayment - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

/*************************************************************************
	Edit Checks for DataInBAFFPremiumPayment 
*************************************************************************/
SET @varLogMsg = 'DataInBAFFPremiumPayment Edit Checks'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_PERA_PP_Zero_Payment				@intEmployersID, @intJobsID, @vcTableName, 'PaymentAmount'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 20
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



/*******************************************************************************************

					DataInBAFFEOIImport
		
********************************************************************************************/
SET @vcTableName = 'DataInBAFFEOIImport'


/*************************************************************************
	Field Rules for DataInBAFFPremiumPayment - including DPM Logging
*************************************************************************/
EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	




/**********************************************************************

	TD #2821
	
	Flag Errored records in BAFF Change analysis tables (if populated)
**********************************************************************/


-- Determine if this interface is tracking changes on inbound BAFF 

DECLARE @intDICount as int

SELECT 	@intDICount = COUNT(*)
FROM	DataInBAFFEmployees
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intLogLoadID

-- if so then mark records in DI, ADHI
IF(@intDICount > 0)
BEGIN


	SET @varLogMsg = 'Inbound Change File - Flag Errored records in DataInBAFFEmployees'
	
	UPDATE	DIH
	SET		ErrorFlag = BI.[ErrorFlag]
	FROM	DataInBAFFEmployees DIH
			INNER JOIN BAFFInEmployees BI
				ON 	DIH.[mapJobsID] = BI.[mapJobsID]
				AND	DIH.[mapFileLoadLogID] = BI.[mapFileLoadLogID]
				AND	DIH.[SSN] = BI.[SSN]
	WHERE	BI.[mapJobsID] = @intJobsID
	AND		BI.[mapFileLoadLogID] = @intLogLoadID
	AND		BI.[ErrorFlag] IS NOT NULL


	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	
	
	SET @varLogMsg = 'Inbound Change File - Flag Errored records in ArchiveDataInBAFFEmployeesHistory'
	
	UPDATE	ADIH
	SET		ErrorFlag = BI.[ErrorFlag]
	FROM	ArchiveDataInBAFFEmployeesHistory ADIH
			INNER JOIN BAFFInEmployees BI
				ON 	ADIH.[mapJobsID] = BI.[mapJobsID]
				AND	ADIH.[mapFileLoadLogID] = BI.[mapFileLoadLogID]
				AND	ADIH.[SSN] = BI.[SSN]
	WHERE	BI.[mapJobsID] = @intJobsID
	AND		BI.[mapFileLoadLogID] = @intLogLoadID
	AND		BI.[ErrorFlag] IS NOT NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		


END

/**********************************************************************

	TD #2821  END MODS
	
**********************************************************************/

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
