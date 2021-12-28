CREATE PROCEDURE stage.sp_Delete_BAFF_DATAIN_Tables
									(
									@intJobsID as int = NULL
									)

AS


/******************************************************************
Purpose :   	This Proc will Delete all the DataOut Tables for 
					the Specifid Employer / Job
					

Inputs  :   	Job ID OR NULL
		
Returns :   	None

Authors	:		Hung Bui			06/20/2003

				Richard W Collins	08/23/2005
				Removed TRUNC. from stored procedure and replaced with DELETE FROM

History:	

Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(1000)
DECLARE	@varSPName		varchar(255)

SET NOCOUNT ON



IF	@intJobsID IS NULL
	BEGIN
		DELETE FROM BAFFInHeader
		DELETE FROM BAFFInEmployees
		DELETE FROM BAFFInEmployeeCoverage
		DELETE FROM BAFFInPendingEmployeeCoverage
		DELETE FROM BAFFInDependents
		DELETE FROM BAFFInDependentCoverage
		DELETE FROM BAFFInBeneficiaryPercentage
		DELETE FROM BAFFInOrgFieldsValues
		DELETE FROM BAFFInTrailer	
		DELETE FROM DataInBAFFSalaryIllustration
		DELETE FROM DataInBAFFCOBCoverage
		DELETE FROM DataInBAFFDependentAdditionalInformation
		DELETE FROM DataInBAFFEmployeeAdditionalInformation 
		DELETE FROM DataInBAFFCOBCoverageAssignment 
		DELETE FROM DataInBAFFNextYearSalaries
		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1

				GOTO ERRORHANDLER
			END
	END

ELSE
	BEGIN
		DELETE	BAFFInHeader
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInEmployees
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInEmployeeCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInPendingEmployeeCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInDependents
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInDependentCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInBeneficiaryPercentage
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInOrgFieldsValues
		WHERE	mapJobsID = @intJobsID

		DELETE	BAFFInTrailer	
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFSalaryIllustration
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFCOBCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFDependentAdditionalInformation
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFEmployeeAdditionalInformation
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFCOBCoverageAssignment
		WHERE	mapJobsID = @intJobsID

		DELETE	DataInBAFFNextYearSalaries
		WHERE	mapJobsID = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END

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
