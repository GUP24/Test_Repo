CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_IncludeEntireTransactionForChangedMembers
							(
							@intJobID as int
							)


AS


/******************************************************************
Purpose :	This proc will ensure that the entire enrollment transaction for 
			any "changed" member is sent in the 834 file.

			It accomplishes this in three steps:
			1.  Loops through all 834 DataIO tables and collects MemberIDs 
				for any change.
			2.  If the change occurred for a dependent, makes sure that his/her
				Subscriber is added to the list so that they will appear in the 
				file as well.
			3.  Loops through all 834 DataIO tables and sets IncludeInFile = 1
				for each MemberID in the list, where mapErrorCode is null and 
				IncludeInFile was previously zero (0).

Inputs  :   JobID
		
Returns :   None

Authors	:	Bobby Viall			10/19/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @sql			varchar(4000)
DECLARE @varTableName	varchar(255)
DECLARE	@intSegmentID	int

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

SET NOCOUNT ON

-- Create temp table to contain a list of MemberIDs that will be sent in the file
SET @varLogMsg = 'Create temp table to contain a list of MemberIDs'

CREATE TABLE #temp (MemberID varchar(36))

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Collect the MemberIDs for any record in any table that is marked as a Change
SET @varLogMsg = 'Cursor: MemberIDs for any record in any table that is marked as a Change'

DECLARE csr CURSOR FAST_FORWARD FOR  
	SELECT	T.TableName, S.mapSegmentID
	FROM    mapJobsSegment JS   
	INNER JOIN mapSegment S  
		ON	JS.mapSegmentID		= S.mapSegmentID  
	INNER JOIN mapTables T  
		ON	S.mapTablesID		= T.mapTablesID  
	WHERE   mapJobsID			= @intJobID  
		AND JS.ActiveSegment	= 1  
		AND S.mapSegmentID		NOT IN (262,264,201,202,203,204,205,206,207,208,261,265,263)  
  
OPEN csr 

FETCH NEXT FROM csr INTO @varTableName, @intSegmentID
WHILE @@fetch_status = 0
	BEGIN
		SET @sql	= '	INSERT INTO #temp 
						SELECT	MemberID 
						FROM	' + @varTableName + '
						WHERE	mapActionCode		IN (''C'', ''N'') 
							AND mapSegmentID		= ' + Cast(@intSegmentID as varchar) + '
							AND mapJobID			= ' + Cast(@intJobID as varchar) + '
							AND mapDirectionFlag	= 0
							AND IncludeInFile		IN (0,1) 
							AND MemberID			NOT IN (SELECT DISTINCT t.MemberID FROM #temp t)	'
		--print @sql
		EXEC(@sql)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END

		FETCH NEXT FROM csr INTO @varTableName, @intSegmentID
	END

CLOSE csr
DEALLOCATE csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

-- Add to #temp table any Subscribers who have Dependents that have changed, but the Subscriber did not change 
-- (we don't want to send a Dependent in a file without their Subscriber also in the file).
SET @varLogMsg = 'Add Subscribers who have Dependents that have changed, but the Subscriber did not change'

INSERT INTO #temp 
	SELECT	INS.SubscriberID
	FROM	DataIO834INS INS
	RIGHT OUTER JOIN #temp t 
		ON	INS.MemberID			= t.MemberID
	WHERE	INS.mapJobID			= @intJobID
		AND INS.mapDirectionFlag	= 0
		AND INS.IsSubscriber		= 0
		AND INS.SubscriberID		NOT IN (SELECT MemberID FROM #temp)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Loop through each table and change IncludeInFile to '1' for each segment for this member, 
-- so that all of the segments that apply to each member will be sent in the file 
-- (only want where IncludeInFile is previously set to zero (0), because we don't want to send errored or blank records)
SET @varLogMsg = 'Cursor: Set IncludeInFile flag = 1'

DECLARE csr CURSOR FAST_FORWARD FOR  
	SELECT	T.TableName, S.mapSegmentID
	FROM    mapJobsSegment JS   
	  INNER JOIN mapSegment S  
	   ON	JS.mapSegmentID		= S.mapSegmentID  
	  INNER JOIN mapTables T  
	   ON	S.mapTablesID		= T.mapTablesID  
	WHERE   JS.mapJobsID		= @intJobID  
		AND	JS.ActiveSegment	= 1  
		AND	S.mapSegmentID		NOT IN (262,264,201,202,203,204,205,206,207,208,261,265,263)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

OPEN csr 

FETCH NEXT FROM csr INTO @varTableName, @intSegmentID
WHILE @@fetch_status = 0
	BEGIN
		-- Set IncludeInFile = 1
		SET @varLogMsg = 'Set IncludeInFile flag = 1' 
		
		SET @sql	= '	UPDATE	DO
						SET		IncludeInFile		= 1
						FROM	' + @varTableName + ' DO
						INNER JOIN #temp t 
							ON	DO.MemberID			= t.MemberID
						WHERE	DO.mapSegmentID		= ' + cast(@intSegmentID as varchar) + '
							AND DO.IncludeInFile	= 0 
							AND DO.mapJobID			= ' + cast(@intJobID as varchar) + '
							AND DO.mapDirectionFlag	= 0
							AND DO.mapErrorCode		IS NULL	'

		EXEC(@sql)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END

		FETCH NEXT FROM csr INTO @varTableName, @intSegmentID
	END

CLOSE csr
DEALLOCATE csr

DROP TABLE #temp

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Change-file logic for INS03 and HD01
SET @varLogMsg = 'Change-file logic for INS03' 

UPDATE	DataIO834INS
SET		INS03_Maintenance_Type_Code	= '021'
FROM	DataIO834INS
WHERE	mapActionCode				= 'N'
	AND	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0

UPDATE	DataIO834INS
SET		INS03_Maintenance_Type_Code = '001'
FROM	DataIO834INS
WHERE	INS03_Maintenance_Type_Code	NOT IN ('021','024')
	AND	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Change HD01 to '021' for new records, or '001' for change records (if it hasn't already been set to '024' for term records)
SET @varLogMsg = 'Change-file logic for HD01'

UPDATE	HD
SET		HD01_Maintenance_Type_Code		= CASE HD.mapActionCode 	
											WHEN 'N'	THEN '021'
											ELSE '001' 
										END
FROM	DataIO834HD HD
WHERE	HD.HD01_Maintenance_Type_Code	!= '024'
	AND	HD.mapJobID						= @intJobID
	AND HD.mapDirectionFlag				= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- FOR CHANGE-ONLY FILES: Exclude loop 2310 unless it is a new record
SET @varLogMsg = 'Exclude 2310: LX segment'

UPDATE 	DataIO834LX
SET 	IncludeInFile				= 99
WHERE 	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0 
	AND mapSegmentID				= 252
	AND IncludeInFile				= 1
	AND	IsNull(mapActionCode, '')	!= 'N'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Exclude 2310: NM1 segment'

UPDATE 	DataIO834NM1
SET 	IncludeInFile				= 99
WHERE 	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0
	AND mapSegmentID				= 253
	AND IncludeInFile				= 1
	AND	IsNull(mapActionCode, '')	!= 'N'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Exclude 2310: N4 segment'	

UPDATE 	DataIO834N4
SET 	IncludeInFile				= 99
WHERE 	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0
	AND mapSegmentID				= 254
	AND IncludeInFile				= 1
	AND	IsNull(mapActionCode, '')	!= 'N'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Exclude 2310: PER segment'	

UPDATE 	DataIO834PER
SET 	IncludeInFile				= 99
WHERE 	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0 
	AND mapSegmentID				= 255
	AND IncludeInFile				= 1
	AND	IsNull(mapActionCode, '')	!= 'N'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Exclude 2310: PLA segment'	

UPDATE 	DataIO834PLA
SET 	IncludeInFile				= 99
WHERE 	mapJobID					= @intJobID
	AND mapDirectionFlag			= 0 
	AND mapSegmentID				= 256
	AND IncludeInFile				= 1
	AND	IsNull(mapActionCode, '')	!= 'N'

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
