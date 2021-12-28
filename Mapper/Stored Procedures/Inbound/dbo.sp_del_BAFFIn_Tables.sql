CREATE PROCEDURE stage.sp_del_BAFFIn_Tables
	@intEmployersID	int,
	@intJobsID	int

AS
/******************************************************************
Purpose :   This will Delete all data from the Inbound tables

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
		
Returns :   None

Authors :	???						Created		???

Notes:		Richard W Collins		Modified	08/23/2005
			Added Error Handling and Comment Block

Sample:

DECLARE @intEmployersID 	int
DECLARE @intJobsID			int
SET 	@intEmployersID 	= xx
SET 	@intJobsID 			= xxx


exec 	sp_del_BAFFIn_Tables @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DELETE FROM BAFFInEmployees

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM BAFFInEmployeeCoverage

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM BAFFInPendingEmployeeCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM BAFFInDependents


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END
DELETE FROM BAFFInDependentCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM BAFFInBeneficiaryPercentage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END
DELETE FROM BAFFInOrgFieldsValues


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM Persons


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM AppPersonCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM PersonCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM PendingPersCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM Dependents


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM AppDependentCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM DependentCoverage


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END
	
DELETE FROM BeneficiaryCoveragePercents


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting data from the BAFFInEmployees Table'
			WHEN 2 THEN 'Error There was a Problem Deleting data from the BAFFInEmployeeCoverage Table'
			WHEN 3 THEN 'Error There was a Problem Deleting data from the BAFFInPendingEmployeeCoverage Table'
			WHEN 4 THEN 'Error There was a Problem Deleting data from the BAFFInDependents Table'
			WHEN 5 THEN 'Error There was a Problem Deleting data from the BAFFInDependentCoverage Table'
			WHEN 6 THEN 'Error There was a Problem Deleting data from the BAFFInBeneficiaryPercentage Table'
			WHEN 7 THEN 'Error There was a Problem Deleting data from the BAFFInOrgFieldsValues Table'
			WHEN 8 THEN 'Error There was a Problem Deleting data from the Persons Table'
			WHEN 9 THEN 'Error There was a Problem Deleting data from the AppPersonCoverage Table'
			WHEN 10 THEN 'Error There was a Problem Deleting data from the PersonCoverage Table'
			WHEN 11 THEN 'Error There was a Problem Deleting data from the PendingPersCoverage Table'
			WHEN 12 THEN 'Error There was a Problem Deleting data from the Dependents Table'
			WHEN 13 THEN 'Error There was a Problem Deleting data from the AppDependentCoverage Table'
			WHEN 14 THEN 'Error There was a Problem Deleting data from the DependentCoverage Table'
			WHEN 15 THEN 'Error There was a Problem Deleting data from the BeneficiaryCoveragePercents Table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
