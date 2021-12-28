CREATE PROCEDURE stage.sp_br_Delete834ArchiveFromHistory
						(
						@intJobsID 		int,
						@intFileLoadLogID 	int
						)

AS


/******************************************************************
Purpose :	This Proc will delete data from Archive%History tables
			a given 834 job and FileLoadLogID

Inputs  :  	@intJobsID, @intFileLoadLogID
		
Returns :  	None

History	:	Richard W Collins		03/22/2005	Created
		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DELETE	ADOH
FROM	ArchiveDataOut834ACTHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834AMTHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834BGNHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834COBHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834DMGHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834DSBHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834DTPHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834GEHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834GSHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834HDHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834HLHHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834ICMHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834IDCHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834IEAHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834INSHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834ISAHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834LUIHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834LXHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834N1History ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834N3History ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834N4History ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834NM1History ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834PERHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834PLAHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834REFHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834SEHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 

DELETE	ADOH
FROM	ArchiveDataOut834STHistory ADOH
WHERE	mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intFileLoadLogID 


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
