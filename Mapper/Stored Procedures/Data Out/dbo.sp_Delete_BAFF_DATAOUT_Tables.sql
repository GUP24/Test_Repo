CREATE PROCEDURE stage.sp_Delete_BAFF_DATAOUT_Tables
									(
									@intJobsID as int = NULL
									)

AS


/******************************************************************
Purpose :   	This Proc will Delete all the DataOut Tables for 
					the Specifid Employer / Job
					

Inputs  :   	EmployersID OR NULL
		
Returns :   	None

Authors	:		Christopher Richards		6/6/2002
				Hung Bui					03/21/2003
											5.0
											
				Richard W Collins			08/23/2005
				Removed Trunc. and replaced with DELETE FROM

History:	

Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(1000)
DECLARE	@varSPName		varchar(255)

SET NOCOUNT ON



IF	@intJobsID IS NULL
	BEGIN
		DELETE FROM DataOutBAFFHeader
		DELETE FROM DataOutBAFFEmployees
		DELETE FROM DataOutBAFFEmployeeCoverage
		DELETE FROM DataOutBAFFEmployeeTerminationCoverage
		DELETE FROM DataOutBAFFEmployeePendingCoverage
		DELETE FROM DataOutBAFFDependents
		DELETE FROM DataOutBAFFDependentCoverage
		DELETE FROM DataOutBAFFDependentTerminationCoverage
		DELETE FROM DataOutBAFFBeneficiaryCoveragePercents
		DELETE FROM DataOutBAFFOrgField
		DELETE FROM DataOutBAFFTrailer	
		DELETE FROM DataOutBAFFSalaryIllustration
		DELETE FROM DataOutBAFFCOBCoverage
		DELETE FROM DataOutBAFFDependentAdditionalInfo
		DELETE FROM DataOutBAFFEmployeeAdditionalInformation 
		DELETE FROM DataOutBAFFCOBCoverageAssignment 
		DELETE FROM DataOutBAFFNextYearSalaries 
		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1

				GOTO ERRORHANDLER
			END
	END

ELSE
	BEGIN
		DELETE	DataOutBAFFHeader
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFEmployees
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFEmployeeCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFEmployeeTerminationCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFEmployeePendingCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFDependents
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFDependentCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFDependentTerminationCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFBeneficiaryCoveragePercents
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFOrgField
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFTrailer	
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFSalaryIllustration
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFCOBCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFDependentAdditionalInfo
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFEmployeeAdditionalInformation
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFCOBCoverageAssignment
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutBAFFNextYearSalaries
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
