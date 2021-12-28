create procedure stage.sp_auto_DeleteBAFFOut
								(
								@intJobsID as int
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

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


-- Job Registry
DELETE
FROM	mapJobsRegistry
WHERE	mapJobsID = @intJobsID

-- Job FTP
DELETE
FROM	mapJobsFTP
WHERE	mapJobsID = @intJobsID

-- Job Encryption
DELETE
FROM	mapJobsEncryption
WHERE	mapJobsID = @intJobsID

-- Job Email
DELETE
FROM	mapJobsEmailTo
WHERE	mapJobsID = @intJobsID

--Process Order
DELETE
FROM	mapProcessOrder
WHERE	mapJobsID = @intJobsID

--Create the BRule
DELETE
FROM	mapBusinessRules
WHERE	mapJobsID = @intJobsID

--mapFileCreator
DELETE
FROM	mapFileCreator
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
