CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_RemoveDuplicateRecord
								(
								@intClientID 		as int, 
								@intJobID 			as int,
								@intJobRunLogID		as int,
								@varTableName		as varchar(255),
								@intDirectionFlag   int = 0,
								@intPrintSQLOnly 	int = 0
								)


AS


/******************************************************************
Purpose :	This procedure will remove duplicate records that were created for track changes / archiving

Inputs  :   ClientID
			JobID
			JobRunLogID
			DirectionFlag
		
Returns :   None

Authors	:	Bobby Viall			10/07/2011

History	:	Bobby Viall			10/20/2011
					Added section to error out duplicate records that match PlanIDs that have already been errored out
			Bobby Viall			10/28/2011
					Updated logging message to include table name

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(500)
DECLARE	@varSQL				varchar(8000)

SET @varStoredProc = 'sp_TrackChanges_834_DataIO_RemoveDuplicateRecord'

SET @varLogMsg = 'Error out duplicate member-level records in ' + @varTableName


-- Error out duplicate records that match PlanIDs that have already been errored out
SET @varSQL = ' UPDATE	di
				SET		IncludeInFile		= 120
				FROM	' + @varTableName + ' di 
				INNER JOIN DataIO834HD do
					ON	di.mapJobID			= do.mapJobID
					AND	di.MemberID			= do.MemberID
					AND	di.mapDirectionFlag	= do.mapDirectionFlag
					AND	di.OptionBAFFCode	= do.OptionBAFFCode		
				WHERE	di.mapJobID			= ' + CAST(@intJobID as varchar) + '
					AND di.mapDirectionFlag	= ' + CAST(@intDirectionFlag as varchar) + ' 
					AND di.mapSegmentID		NOT BETWEEN 248 AND 260 
					AND	do.IncludeInFile	!= 1 '

IF (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)


-- Error duplicate record that does NOT match the PlanID of the latest active record
SET @varSQL = ' UPDATE	di
				SET		IncludeInFile					= 121
				FROM	' + @varTableName + ' di 
				INNER JOIN DataIO834DTP d9
					ON	di.mapJobID						= d9.mapJobID
					AND	di.MemberID						= d9.MemberID
					AND	di.mapDirectionFlag				= d9.mapDirectionFlag
					AND	di.OptionBAFFCode				= d9.OptionBAFFCode	
					AND d9.DTP01_Date_Time_Qualifier	= ''349''	
				INNER JOIN DataIO834DTP d8
					ON	di.mapJobID						= d8.mapJobID
					AND	di.MemberID						= d8.MemberID
					AND	di.mapDirectionFlag				= d8.mapDirectionFlag
					AND	di.OptionBAFFCode				!= d8.OptionBAFFCode	
					AND d8.DTP01_Date_Time_Qualifier	= ''349''	
				WHERE	di.mapJobID						= ' + CAST(@intJobID as varchar) + '
					AND di.mapDirectionFlag				= ' + CAST(@intDirectionFlag as varchar) + '
					AND di.mapSegmentID					NOT BETWEEN 248 AND 260 
					AND d9.DTP03_Date_Time_Period		IS NOT NULL
					AND d8.DTP03_Date_Time_Period		IS NULL '

IF (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)
	

-- Error out duplicate records for loops other than 2300
SET @varSQL = ' UPDATE	dio
				SET		IncludeInFile		= 122
				FROM	' + @varTableName + ' dio  
				INNER JOIN (	SELECT	RecordID, Rank() OVER (	PARTITION BY mapSegmentID, MemberID
																ORDER BY IsNull(OptionBAFFCode,0), RecordID) AS ActivityRank  
								FROM ' + @varTableName + '   
								WHERE	mapJobID				= ' + CAST(@intJobID as varchar) + ' 
									AND mapDirectionFlag		= ' + CAST(@intDirectionFlag as varchar) + ' 
									AND mapSegmentID			NOT BETWEEN 248 AND 260
									AND IncludeInFile			= 1
							)	AS Latest  
					ON	Latest.RecordID		= dio.RecordID  
				WHERE	Latest.ActivityRank	> 1 '

IF (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)
	

-- Error out duplicate records for loop 2300
SET @varSQL = ' UPDATE	dio
				SET		IncludeInFile		= 123
				FROM	' + @varTableName + ' dio  
				INNER JOIN (	SELECT	RecordID, Rank() OVER (	PARTITION BY mapSegmentID, MemberID, IsNull(OptionBAFFCode,''''), mapDMTableID
																ORDER BY IsNull(OptionBAFFCode,0), RecordID) AS ActivityRank  
								FROM ' + @varTableName + '   
								WHERE	mapJobID				= ' + CAST(@intJobID as varchar) + ' 
									AND mapDirectionFlag		= ' + CAST(@intDirectionFlag as varchar) + ' 
									AND mapSegmentID			BETWEEN 248 AND 260
									AND IncludeInFile			= 1
							)	AS Latest  
					ON	Latest.RecordID		= dio.RecordID  
				WHERE	Latest.ActivityRank	> 1 '

IF (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)

EXEC sp_dp_LogDataProcessorState				@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1
  		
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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
