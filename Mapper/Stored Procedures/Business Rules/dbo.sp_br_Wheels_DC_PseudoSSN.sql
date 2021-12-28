create procedure stage.sp_br_Wheels_DC_PseudoSSN
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will update DC PseudoSSN with Employee SSN

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/01/2002

History:	Hung Bui		11/01/2002		Created

Notes:		

Sample:

exec 	sp_br_Wheels_DC_PseudoSSN 22, 250
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 250
*/

UPDATE	DC
SET		DC.PseudoSSN = P.SSN
FROM	DataOutBAFFEmployees AS P
		INNER JOIN DataOutBAFFDependents AS D
			ON D.PersonsMapperID = P.PersonsMapperID
		INNER JOIN DataOutBAFFDependentCoverage AS DC
			ON DC.DependentsMapperID = D.DependentsMapperID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID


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
			WHEN 1 THEN 'Error There was a Problem updating DC PseudoSSN field.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
