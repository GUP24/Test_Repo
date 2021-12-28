CREATE PROCEDURE stage.sp_br_CleanHistoryTables 
				(
					@DaysToKeep 	int = 90,
					@DPMonitorDaysToKeep int = 180,
					@int834Only		int = 1
				)

AS


/******************************************************************
Purpose :	This Proc will delete data from history tables for all jobs
			past a certain # of days for all jobs
			
			-- Richard W Collins 	5/12/1005	
			Additionally we can now filter on 834 only

Inputs  :   @DaysToKeep	= # of days to keep (defaults to 90).  All data older that 
			this will be deleted
			
			@int834Only = Delete history for 834 jobs only set equal to 1 for 834 only
			
		
Returns :   none


History:	Nathan Johnson 		02/28/2005	Created

			Richard W Collins	05/12/2005	Modified
			Added @int834Only optional parameter allowing 834 history deletion 
			only.

			Richard W Collins	05/14/2007	Modified	TD #2319 and ITG #53925
			Added code to delete data from PreLoad BAFF Change analysis
			table ArchiveDataInBAFFEmployeesHistory older than @DaysToKeep days

  
			Richard W Collins	07/31/2007	Modified	TD #2443 (BAEDI) and ITG #60402
   			Updated delete script to delete for DP jobs
   			Added update to remove mapDataProcessorMonitor logging beyond @DPMonitorDaysToKeep days
   
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intMinFileLoadLogID	int

/*-------------------------------------

DECLARE @DaysToKeep as	int
DECLARE @DPMonitorDaysToKeep as int
DECLARE @int834Only as int 
DECLARE	@PrintSQL	bit

SET	@DaysToKeep 	= 90
SET @DPMonitorDaysToKeep = 180
SET @int834Only = 1
STE @PrintSQL	= 0

	
DECLARE @DPMonitorDaysToKeep as int
SET @DPMonitorDaysToKeep = 180
  -------------------------------------*/

DECLARE @TableName 	varchar(255),
	@sql 		varchar(8000)


IF @DaysToKeep <= 0
	RETURN

SELECT  @intMinFileLoadLogID = max(mapFileLoadLogID)
FROM 	mapFileLoadLog
where 	LoadDateTime <= dateadd(dd, -@DaysToKeep, getdate())

IF(@int834Only = 1)
	BEGIN
	
		delete ADOH
		from 	ArchiveDataOut834ACTHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK1History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK2History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK3History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK4History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK5History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AK9History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834AMTHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834BGNHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834COBHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834DMGHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834DSBHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834DTPHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834GEHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834GSHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834HDHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834HLHHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834ICMHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834IDCHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834IEAHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834INSHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834ISAHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834LUIHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834LXHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834N1History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834N3History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834N4History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834NM1History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834PERHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834PLAHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834REFHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834SEHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834STHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

		delete ADOH
		from 	ArchiveDataOut834TA1History ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		
		
		-- Delete Ancient History
		delete ADOH
		from 	ArchiveDataOut834ACTAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK1AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK2AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK3AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK4AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK5AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AK9AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834AMTAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834BGNAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834COBAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834DMGAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834DSBAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834DTPAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834GEAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834GSAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834HDAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834HLHAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834ICMAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834IDCAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834IEAAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834INSAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834ISAAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834LUIAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834LXAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834N1AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834N3AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834N4AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834NM1AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834PERAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834PLAAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834REFAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834SEAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834STAncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID


		delete ADOH
		from 	ArchiveDataOut834TA1AncientHistory ADOH
		where	ADOH.mapFileLoadLogID < @intMinFileLoadLogID
		

	END
ELSE
	BEGIN
		DECLARE csr CURSOR FAST_FORWARD FOR
		SELECT	DISTINCT MT.HistoryTableName
		FROM	mapTables MT
		INNER JOIN mapFieldFormats MFF 
			ON MT.mapTablesID = MFF.mapTablesID
		INNER JOIN mapJobsFileFormats JFF 
			ON MFF.mapFileFormatsID = JFF.mapFileFormatsID
		INNER JOIN mapJobs J
			ON J.mapJobsID = JFF.mapJobsID
		INNER JOIN sys.objects so
			ON so.type = 'u'
			AND MT.HistoryTableName = so.name
		WHERE	J.ActiveJob = 1
		AND	MT.HistoryTableName IS NOT NULL 	
		AND	so.schema_id = 1 				-- only tables owned by 'dbo'
		ORDER BY MT.HistoryTableName
		
		OPEN csr
	
	
		FETCH NEXT FROM csr INTO @TableName

		WHILE @@FETCH_STATUS=0
		BEGIN

			SELECT  @intMinFileLoadLogID = max(mapFileLoadLogID)
			FROM mapFileLoadLog
			where LoadDateTime <= dateadd(dd, -@DaysToKeep, getdate())


			set @sql = '
				delete ADOH
				from 	' + @TableName + ' ADOH
				where	ADOH.mapFileLoadLogID < ' + Cast(@intMinFileLoadLogID as varchar) + '
				'

			-- PRINT ONLY for NON-834
			print @sql
			

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
			FETCH NEXT FROM csr INTO @TableName
		END

		CLOSE csr
		DEALLOCATE csr

END


/************************************************************************
	-- TD #2319
	Delete Archive History Inbound data for BAFF Preload change analysis.
	
	This is keep the ArchiveDataInBAFFEmployeesHistory from becoming too large
	for efficiently retriving History in the Pre load Change analysis
************************************************************************/

DELETE 	AH
FROM 	ArchiveDataInBAFFEmployeesHistory AH
		INNER JOIN mapFileLoadLog ML
			ON ML.mapFileLoadlogID = AH.mapFileLoadLogID
WHERE 	DATEDIFF(d,ML.[LoadDateTime] ,GETDATE()) > @DaysToKeep


/************************************************************************
	-- TD #2319
	Delete Archive History Inbound data for SOM Preload change analysis.
	
	This is keep the ArchiveDataInStateofMichiganEMHistory from becoming too large
	for efficiently retriving History in the Pre load Change analysis for the SOM H01
************************************************************************/


DELETE 	AH
FROM	ArchiveDataInStateofMichiganEMHistory ah
		INNER JOIN mapFileLoadLog ML
			ON ML.mapFileLoadlogID = AH.mapFileLoadLogID
WHERE 	DATEDIFF(d,ML.[LoadDateTime] ,GETDATE()) > @DaysToKeep

/************************************************************************
	-- TD #2443
	Delete DataProcessorMonitor Log  History 
************************************************************************/

DELETE	DP
FROM	mapDataProcessorMonitor DP
		INNER JOIN mapFileLoadLog ML
			ON ML.mapFileLoadlogID = DP.mapFileLoadLogID
WHERE 	DATEDIFF(d,ML.[LoadDateTime] ,GETDATE()) > @DPMonitorDaysToKeep




RETURN

ERRORHANDLER:
	CLOSE csr
	DEALLOCATE csr

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error executing Dynamic SQL for History Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go
