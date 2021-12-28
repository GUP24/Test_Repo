CREATE PROCEDURE stage.sp_Delete_pbBAFF_DATAOUT_Tables
									(
									@intJobsID as int = NULL
									)

AS


/******************************************************************
Purpose :   	This Proc will Delete all the plane.biz DataOut Tables for 
					the Specifid Employer / Job
					

Inputs  :   	EmployersID OR NULL
		
Returns :   	None

Authors	:		Gopala								11/04/2008

History:	

Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(1000)
DECLARE	@varSPName		varchar(255)

SET NOCOUNT ON

SET @intJobsID = NULL

IF	@intJobsID IS NULL
	BEGIN
		DELETE FROM DataOutpbBAFFEmployees
		DELETE FROM DataOutpbBAFFEmployeeCoverage
		DELETE FROM DataOutpbBAFFDependents
		DELETE FROM DataOutpbBAFFDependentCoverage

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1

				GOTO ERRORHANDLER
			END
	END

ELSE
	BEGIN
		DELETE	DataOutpbBAFFEmployees
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutpbBAFFEmployeeCoverage
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutpbBAFFDependents
		WHERE	mapJobsID = @intJobsID

		DELETE	DataOutpbBAFFDependentCoverage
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
