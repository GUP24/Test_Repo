create procedure stage.sp_auto_DeleteBAFFIn
								(
								@intJobsID as int						
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/06/2002

History:	

Notes:		

Sample:

exec 	sp_auto_DeleteBAFFIn	xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


--FileLoadLocations
DELETE
FROM	mapFileLoadLocations
WHERE	mapJobsID = @intJobsID

--Process Order
DELETE
FROM	mapProcessOrder
WHERE	mapJobsID = @intJobsID

--Business Rule
DELETE
FROM	mapBusinessRules
WHERE	mapJobsID = @intJobsID

--mapFileCreator
DELETE
FROM	mapFileCreator
WHERE	mapJobsID = @intJobsID

--ErrorReport
DELETE
FROM	mapErrorReport
WHERE	mapJobsID = @intJobsID

--Jobs File Formats
DELETE
FROM	mapJobsFileFormats 
WHERE	mapJobsID = @intJobsID

--Job Prefs
DELETE
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID

--Delete the Job
DELETE
FROM	mapJobs
WHERE	mapJobsID = @intJobsID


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
