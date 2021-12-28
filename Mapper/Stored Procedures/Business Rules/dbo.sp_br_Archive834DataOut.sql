CREATE PROCEDURE stage.sp_br_Archive834DataOut
						(
						@intJobsID 		int,
						@intTestMode 	int
						)

AS


/******************************************************************
Purpose :	This Proc will archive data for 834 DataOut Tables

Inputs  :   	@intJobsID, @intTestMode
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	Nathan Johnson		06/30/2004	Modified
			Changed the proc to archive ALL records to Archive% and 
			Archive%History tables.
			
			Richard Collins		08/07/2007	TD #2443 (BAEDI)
			Rewrote procedure to use static SQL and New Ancient History Table logic
			


*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

/**********************************************************************************************	
	Do not Archive in test mode
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN
	/**********************************************************************************************	
	--		DELETE Old History for this Job
	**********************************************************************************************/
	DELETE ADOH
	FROM 	ArchiveDataOut834ACTHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK1History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK2History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK3History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK4History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK5History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AK9History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834AMTHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834BGNHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834COBHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834DMGHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834DSBHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834DTPHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834GEHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834GSHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834HDHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834HLHHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834ICMHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834IDCHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834IEAHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834INSHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834ISAHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834LUIHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834LXHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834N1History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834N3History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834N4History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834NM1History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834PERHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834PLAHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834REFHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834SEHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834STHistory ADOH
	WHERE	ADOH.mapJobsID = @intJobsID


	DELETE ADOH
	FROM 	ArchiveDataOut834TA1History ADOH
	WHERE	ADOH.mapJobsID = @intJobsID
	
	/**********************************************************************************************	
	--		INSERT NEW History for this Job
	**********************************************************************************************/	
	INSERT	INTO ArchiveDataOut834ACTHistory
	SELECT	*
	FROM	DataOut834ACT
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK1History
	SELECT	*
	FROM	DataOut834AK1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK1History
	SELECT	*
	FROM	DataOut834AK1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK2History
	SELECT	*
	FROM	DataOut834AK2
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	

	INSERT	INTO ArchiveDataOut834AK3History
	SELECT	*
	FROM	DataOut834AK3
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK4History
	SELECT	*
	FROM	DataOut834AK4
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AK5History
	SELECT	*
	FROM	DataOut834AK5
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AK9History
	SELECT	*
	FROM	DataOut834AK9
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AMTHistory
	SELECT	*
	FROM	DataOut834AMT
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834BGNHistory
	SELECT	*
	FROM	DataOut834BGN
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834COBHistory
	SELECT	*
	FROM	DataOut834COB
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		

	INSERT	INTO ArchiveDataOut834DMGHistory
	SELECT	*
	FROM	DataOut834DMG
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834DSBHistory
	SELECT	*
	FROM	DataOut834DSB
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		

	INSERT	INTO ArchiveDataOut834DTPHistory
	SELECT	*
	FROM	DataOut834DTP
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
			
	INSERT	INTO ArchiveDataOut834GEHistory
	SELECT	*
	FROM	DataOut834GE
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834GSHistory
	SELECT	*
	FROM	DataOut834GS
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
		
	INSERT	INTO ArchiveDataOut834HDHistory
	SELECT	*
	FROM	DataOut834HD
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834HLHHistory
	SELECT	*
	FROM	DataOut834HLH
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834ICMHistory
	SELECT	*
	FROM	DataOut834ICM
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1				
	
	INSERT	INTO ArchiveDataOut834IDCHistory
	SELECT	*
	FROM	DataOut834IDC
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1				
	
	INSERT	INTO ArchiveDataOut834IEAHistory
	SELECT	*
	FROM	DataOut834IEA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834INSHistory
	SELECT	*
	FROM	DataOut834INS
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834ISAHistory
	SELECT	*
	FROM	DataOut834ISA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834LUIHistory
	SELECT	*
	FROM	DataOut834LUI
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834LXHistory
	SELECT	*
	FROM	DataOut834LX
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N1History
	SELECT	*
	FROM	DataOut834N1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N3History
	SELECT	*
	FROM	DataOut834N3
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N4History
	SELECT	*
	FROM	DataOut834N4
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834NM1History
	SELECT	*
	FROM	DataOut834NM1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834PERHistory
	SELECT	*
	FROM	DataOut834PER
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834PLAHistory
	SELECT	*
	FROM	DataOut834PLA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834REFHistory
	SELECT	*
	FROM	DataOut834REF
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834SEHistory
	SELECT	*
	FROM	DataOut834SE
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834STHistory
	SELECT	*
	FROM	DataOut834ST
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834TA1History
	SELECT	*
	FROM	DataOut834TA1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1				
	
	/**********************************************************************************************	
	--		INSERT NEW Ancient History for this Job
	**********************************************************************************************/		
	INSERT	INTO ArchiveDataOut834ACTAncientHistory
	SELECT	*
	FROM	DataOut834ACT
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK1AncientHistory
	SELECT	*
	FROM	DataOut834AK1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK1AncientHistory
	SELECT	*
	FROM	DataOut834AK1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK2AncientHistory
	SELECT	*
	FROM	DataOut834AK2
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	

	INSERT	INTO ArchiveDataOut834AK3AncientHistory
	SELECT	*
	FROM	DataOut834AK3
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1
	
	INSERT	INTO ArchiveDataOut834AK4AncientHistory
	SELECT	*
	FROM	DataOut834AK4
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AK5AncientHistory
	SELECT	*
	FROM	DataOut834AK5
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AK9AncientHistory
	SELECT	*
	FROM	DataOut834AK9
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834AMTAncientHistory
	SELECT	*
	FROM	DataOut834AMT
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1	
	
	INSERT	INTO ArchiveDataOut834BGNAncientHistory
	SELECT	*
	FROM	DataOut834BGN
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834COBAncientHistory
	SELECT	*
	FROM	DataOut834COB
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		

	INSERT	INTO ArchiveDataOut834DMGAncientHistory
	SELECT	*
	FROM	DataOut834DMG
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834DSBAncientHistory
	SELECT	*
	FROM	DataOut834DSB
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		

	INSERT	INTO ArchiveDataOut834DTPAncientHistory
	SELECT	*
	FROM	DataOut834DTP
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
			
	INSERT	INTO ArchiveDataOut834GEAncientHistory
	SELECT	*
	FROM	DataOut834GE
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
	INSERT	INTO ArchiveDataOut834GSAncientHistory
	SELECT	*
	FROM	DataOut834GS
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
		
	INSERT	INTO ArchiveDataOut834HDAncientHistory
	SELECT	*
	FROM	DataOut834HD
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834HLHAncientHistory
	SELECT	*
	FROM	DataOut834HLH
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834ICMAncientHistory
	SELECT	*
	FROM	DataOut834ICM
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1				
	
	INSERT	INTO ArchiveDataOut834IDCAncientHistory
	SELECT	*
	FROM	DataOut834IDC
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1				
	
	INSERT	INTO ArchiveDataOut834IEAAncientHistory
	SELECT	*
	FROM	DataOut834IEA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834INSAncientHistory
	SELECT	*
	FROM	DataOut834INS
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834ISAAncientHistory
	SELECT	*
	FROM	DataOut834ISA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834LUIAncientHistory
	SELECT	*
	FROM	DataOut834LUI
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834LXAncientHistory
	SELECT	*
	FROM	DataOut834LX
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N1AncientHistory
	SELECT	*
	FROM	DataOut834N1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N3AncientHistory
	SELECT	*
	FROM	DataOut834N3
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834N4AncientHistory
	SELECT	*
	FROM	DataOut834N4
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834NM1AncientHistory
	SELECT	*
	FROM	DataOut834NM1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834PERAncientHistory
	SELECT	*
	FROM	DataOut834PER
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834PLAAncientHistory
	SELECT	*
	FROM	DataOut834PLA
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834REFAncientHistory
	SELECT	*
	FROM	DataOut834REF
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834SEAncientHistory
	SELECT	*
	FROM	DataOut834SE
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834STAncientHistory
	SELECT	*
	FROM	DataOut834ST
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1			
	
	INSERT	INTO ArchiveDataOut834TA1AncientHistory
	SELECT	*
	FROM	DataOut834TA1
	WHERE	mapJobsID = @intJobsID
	AND		ArchiveData = 1		
	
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
