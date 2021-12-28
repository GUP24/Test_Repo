create procedure stage.sp_Conversion_BAFF_Out_45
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

History:	

Notes:		

Sample:

exec 	sp_Conversion_BAFF_Out_45 	54, 211
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime

/*
DECLARE	@intEmployersID int, 
		@intJobsID 		int
		
SELECT	@intEmployersID	= 54, 
		@intJobsID 		= 211
*/

set nocount on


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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'TerminationDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'RetirementDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LOADate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DeathDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ClassDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OrgDate1',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OrgDate2',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OrgDate3',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OrgDate4',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OrgDate5',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AddressChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LOAReturnDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareAEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LocationChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LTDDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LTDReturnDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate',	101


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


/*************************************************************************
************		DataOutBAFFDependents					**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependents'

-- Convert input code to appropriate code
EXEC sp_Conversion 			@intEmployersID, @intJobsID, @vcTableName

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareAEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'MedicareBEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate',		101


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


/*************************************************************************
************		DataOutBAFFSalaryIllustration				**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFSalaryIllustration'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName


/*************************************************************************
************		DataOutBAFFCOBCoverage					**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFCOBCoverage'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OIEffectiveDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'OITerminationDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName


/*************************************************************************
************		DataOutBAFFDependentAdditionalInfo				**************
*************************************************************************/
SET @vcTableName = 'DataOutBAFFDependentAdditionalInfo'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'DataChangeDate',		1000


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageChangeDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'DataChangeDate',	1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageCostChangeDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRAEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'DataChangeDate',		1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'ProductStartDate',		101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFBeneficiaryCoveragePercents', 'DataChangeDate',	1000

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFOrgField', 'DataChangeDate',	1000


-- Convert input code to appropriate code
EXEC sp_Conversion 				@intEmployersID, @intJobsID, @vcTableName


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
