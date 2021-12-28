create procedure stage.sp_Conversion_BAFF_Out_66
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					11/03/2004	Add code for BCP AssignmentDate

			Thuy Bui					06/07/2005	6.6
			
			Richard W Collins			03/10/2008	TD #2895 (BAEDI) and ITG #75942
													Added formatting for new VerificationChangeDate 
													in BAFF 6.6+
			
Notes:		

Sample:

exec 	sp_Conversion_BAFF_Out_66 	54, 211
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime

/*
DECLARE	@intEmployersID int, 
		@intJobsID 		int
		
SELECT	@intEmployersID	= xxx, 
		@intJobsID 		= xxx
*/

SET NOCOUNT ON


/*************************************************************************
************		DataOutBAFFEmployees					**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFEmployees'

-- Convert ClassID
EXEC sp_conversion_ClassID			@intEmployersID, @intJobsID, @vcTableName, 'ClassID'

-- Convert PayCycleID
EXEC sp_conversion_PayCycleID		@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

-- OrgFields
EXEC sp_conversion_OrgFieldsValues 	@intEmployersID, @intJobsID, @vcTableName, 1, 9

EXEC sp_Conversion 					@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'HireDate', 			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'TerminationDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'RetirementDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'LOADate',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'DeathDate',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'ClassDate',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'OrgDate1',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'OrgDate2',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'OrgDate3',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'OrgDate4',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'OrgDate5',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'AddressChangeDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'LOAReturnDate',		101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'MedicareABeginDate',101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'MedicareAEndDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'MedicareBBeginDate',101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'MedicareBEndDate',	101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'LocationChangeDate',101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'LTDDate',			101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'LTDReturnDate',		101
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',	1000


/*************************************************************************
************	DataOutBAFFEmployeeAdditionalInformation	**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFEmployeeAdditionalInformation'

EXEC sp_Conversion 					@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',	1000


/*************************************************************************
************		DataOutBAFFEmployeeCoverage				**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFEmployeeCoverage'

-- Convert ProductsID
EXEC sp_conversion_ProductsID	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID 	@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'PaidThroughDate',			101


/*************************************************************************
************		DataOutBAFFEmployeePendingCoverage		**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFEmployeePendingCoverage'

-- Convert ProductsID
EXEC sp_conversion_ProductsID	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID 	@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',	1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101


/*************************************************************************
************		DataOutBAFFDependents					**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependents'

-- Convert input code to appropriate code
EXEC sp_Conversion 			@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DateOfBirth', 				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareAEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBBeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DeathDate',					101
-- TD #2895
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'VerificationChangeDate',	101

/*************************************************************************
************		DataOutBAFFDependentCoverage			**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependentCoverage'


-- Convert ProductsID
EXEC sp_conversion_ProductsID	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID 	@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',	101


/*************************************************************************
************		DataOutBAFFBeneficiaryCoveragePercents	**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFBeneficiaryCoveragePercents'


-- Convert ProductsID
EXEC sp_conversion_ProductsID	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID 	@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',		101


/*************************************************************************
************		DataOutBAFFSalaryIllustration				**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFSalaryIllustration'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


/*************************************************************************
************		DataOutBAFFCOBCoverage					**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFCOBCoverage'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OIEffectiveDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OITerminationDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


/*************************************************************************
************		DataOutBAFFCOBCoverageAssignment 		**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFCOBCoverageAssignment'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',		101


/*************************************************************************
************		DataOutBAFFNextYearSalaries  			**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFNextYearSalaries'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName


/*************************************************************************
************		DataOutBAFFDependentAdditionalInfo		**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependentAdditionalInfo'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


/*************************************************************************
************		DataOutBAFFEmployeeTerminationCoverage		**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFEmployeeTerminationCoverage'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'PaidThroughDate',			101


/*************************************************************************
************		DataOutBAFFDependentTerminationCoverage	**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependentTerminationCoverage'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',					101	
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationAssignmentDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',	101


/*************************************************************************
************		DataOutBAFFOrgField						**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFOrgField'

EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
