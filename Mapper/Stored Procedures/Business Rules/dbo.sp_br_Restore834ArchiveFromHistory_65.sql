create procedure stage.sp_br_Restore834ArchiveFromHistory_65
						(
						@intJobsID 		int,
						@intFileLoadLogID 	int
						)

AS


/******************************************************************
Purpose :	This Proc will restore data from Archive%History tables
			into the Archive% tables for an 834 Job given the
			FileLoadLogID that we want to restore from.
			
			This stored procedure is derived from the sp_br_Restore834ArchiveFromHistory
			but does not delete data from the Archive prior to execution.
			
			This procedure also includes the debugging parameter @intPrintSQLOnly
			

Inputs  :  	@intJobsID, @intFileLoadLogID
		
Returns :  	None

History	:	Richard W Collins	02/28/2005		Created
		
			Nathan Johnson		03/14/2005		Modified
			Changed the proc to use static SQL instead of dynamic, so that
			the execution plan will be pre-compiled and it will run faster.

			Richard W Collins	08/07/2007		Modified
			TD #2443 -- Added Ancient History Logic
		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varSQL			varchar(8000)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varHistoryTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

-- Check to see if we are restoring from History 1st

IF(EXISTS(SELECT mapFileLoadLogID from ArchiveDataOut834ISAHistory WHERE mapJobsID = @intJobsID and mapFileLoadLogID = @intFileLoadLogID))
BEGIN

-- RESTORE FROM 834 HISTORY
INSERT	INTO ArchiveDataOut834ACT
	SELECT	*
	FROM	ArchiveDataOut834ACTHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834AMT
	SELECT	*
	FROM	ArchiveDataOut834AMTHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834BGN
	SELECT	*
	FROM	ArchiveDataOut834BGNHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834COB
	SELECT	*
	FROM	ArchiveDataOut834COBHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DMG
	SELECT	*
	FROM	ArchiveDataOut834DMGHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DSB
	SELECT	*
	FROM	ArchiveDataOut834DSBHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DTP
	SELECT	*
	FROM	ArchiveDataOut834DTPHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834GE
	SELECT	*
	FROM	ArchiveDataOut834GEHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834GS
	SELECT	*
	FROM	ArchiveDataOut834GSHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834HD
	SELECT	*
	FROM	ArchiveDataOut834HDHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834HLH
	SELECT	*
	FROM	ArchiveDataOut834HLHHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ICM
	SELECT	*
	FROM	ArchiveDataOut834ICMHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834IDC
	SELECT	*
	FROM	ArchiveDataOut834IDCHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834IEA
	SELECT	*
	FROM	ArchiveDataOut834IEAHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834INS
	SELECT	*
	FROM	ArchiveDataOut834INSHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ISA
	SELECT	*
	FROM	ArchiveDataOut834ISAHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834LUI
	SELECT	*
	FROM	ArchiveDataOut834LUIHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834LX
	SELECT	*
	FROM	ArchiveDataOut834LXHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N1
	SELECT	*
	FROM	ArchiveDataOut834N1History
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N3
	SELECT	*
	FROM	ArchiveDataOut834N3History
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N4
	SELECT	*
	FROM	ArchiveDataOut834N4History
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834NM1
	SELECT	*
	FROM	ArchiveDataOut834NM1History
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834PER
	SELECT	*
	FROM	ArchiveDataOut834PERHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834PLA
	SELECT	*
	FROM	ArchiveDataOut834PLAHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834REF
	SELECT	*
	FROM	ArchiveDataOut834REFHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834SE
	SELECT	*
	FROM	ArchiveDataOut834SEHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ST
	SELECT	*
	FROM	ArchiveDataOut834STHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

END
ELSE
BEGIN


-- RESTORE FROM 834 ANCIENT HISTORY
INSERT	INTO ArchiveDataOut834ACT
	SELECT	*
	FROM	ArchiveDataOut834ACTAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834AMT
	SELECT	*
	FROM	ArchiveDataOut834AMTAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834BGN
	SELECT	*
	FROM	ArchiveDataOut834BGNAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834COB
	SELECT	*
	FROM	ArchiveDataOut834COBAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DMG
	SELECT	*
	FROM	ArchiveDataOut834DMGAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DSB
	SELECT	*
	FROM	ArchiveDataOut834DSBAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834DTP
	SELECT	*
	FROM	ArchiveDataOut834DTPAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834GE
	SELECT	*
	FROM	ArchiveDataOut834GEAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834GS
	SELECT	*
	FROM	ArchiveDataOut834GSAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834HD
	SELECT	*
	FROM	ArchiveDataOut834HDAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834HLH
	SELECT	*
	FROM	ArchiveDataOut834HLHAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ICM
	SELECT	*
	FROM	ArchiveDataOut834ICMAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834IDC
	SELECT	*
	FROM	ArchiveDataOut834IDCAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834IEA
	SELECT	*
	FROM	ArchiveDataOut834IEAAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834INS
	SELECT	*
	FROM	ArchiveDataOut834INSAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ISA
	SELECT	*
	FROM	ArchiveDataOut834ISAAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834LUI
	SELECT	*
	FROM	ArchiveDataOut834LUIAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834LX
	SELECT	*
	FROM	ArchiveDataOut834LXAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N1
	SELECT	*
	FROM	ArchiveDataOut834N1AncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N3
	SELECT	*
	FROM	ArchiveDataOut834N3AncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834N4
	SELECT	*
	FROM	ArchiveDataOut834N4AncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834NM1
	SELECT	*
	FROM	ArchiveDataOut834NM1AncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834PER
	SELECT	*
	FROM	ArchiveDataOut834PERAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834PLA
	SELECT	*
	FROM	ArchiveDataOut834PLAAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834REF
	SELECT	*
	FROM	ArchiveDataOut834REFAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834SE
	SELECT	*
	FROM	ArchiveDataOut834SEAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID

INSERT	INTO ArchiveDataOut834ST
	SELECT	*
	FROM	ArchiveDataOut834STAncientHistory
	WHERE	mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intFileLoadLogID



END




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
