CREATE PROCEDURE stage.sp_del_mapLogChanges
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will:
			1) Move data from mapLogChanges to mapLogChangesHistory
			2) Delete data from mapLogChanges

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			03/13/2003

History:	

Notes:		

Sample:

exec 	sp_del_mapLogChanges 49, 12
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


INSERT	INTO mapLogChangesHistory

SELECT	*
FROM	mapLogChanges
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


DELETE
FROM	mapLogChanges
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Inserting data into the mapLogChangesHistory Table.'
			WHEN 2 THEN 'Error There was a Problem Deleting data from mapLogChanges Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
