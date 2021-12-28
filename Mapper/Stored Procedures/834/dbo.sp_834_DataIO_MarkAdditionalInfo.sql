CREATE PROCEDURE [stage].[sp_834_DataIO_MarkAdditionalInfo]
								(
								@intJobID 				as int,
								@varNewAdditionalInfo	as varchar(254),
								@varOptionalAndSQL		as varchar(2000) = '',
								@intPrintSQLOnly		as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will update all AdditionalInformation fields for all records
			on a given 834 job ID  (Optional - restricted by "AND SQL" ( [AND INS02 = 'Y'] for example)

Inputs  :   intJobID				- 	mapJobID
			varNewAdditionalInfo	-	Value to update AdditionalInformation
			varOptionalAndSQL		-	AND Statement to further restrict update of AdditionalInformation
		
Returns :   None

Authors	:	Bobby Viall				04/07/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intRecordCount			int
DECLARE @intRecordPosition		int
DECLARE @nvcTableName			nvarchar(200)
DECLARE @nvcSQL					nvarchar(2000)
DECLARE	@nvarNewAdditionalInfo  nvarchar(127)
DECLARE	@nvarOptionalAndSQL  	nvarchar(1000)



DECLARE	@tblDataIO834Tables	table	(TableName varchar(100), ProcessOrder int identity (1,1))

SET NOCOUNT ON

SET @nvarNewAdditionalInfo = Cast(@varNewAdditionalInfo as nvarchar)
SET @nvarOptionalAndSQL = Cast(@varOptionalAndSQL as nvarchar)

/******************************************************
	Load table variable with DataIO834 Table names		
******************************************************/
INSERT INTO	@tblDataIO834Tables (TableName)
	SELECT	Distinct T.TableName
	FROM   	mapLoop L
	INNER JOIN mapJobsLoop JL 		
		ON	L.mapLoopID			= JL.mapLoopID
	INNER JOIN mapLoopSegment LS 	
		ON	L.mapLoopID			= LS.mapLoopID
	INNER JOIN mapSegment S  	
		ON	LS.mapSegmentID		= S.mapSegmentID
	INNER JOIN mapTables T  	
		ON	T.mapTablesID		= S.mapTablesID
	INNER JOIN mapJobsSegment JS 	
		ON 	JL.mapJobsID 		= JS.mapJobsID
		AND	JS.mapSegmentID		= S.mapSegmentID						
	WHERE	JS.[mapJobsID] 		= @intJobID
		AND	JS.[ActiveSegment]  = 1
		AND	JL.[mapLoopID] 		>= 8
		AND	JL.[mapLoopID]		<= 19

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**************************************************************************************
	Set up record count (total records) and record position (current record)
**************************************************************************************/
SET		@intRecordPosition	=	1

SELECT	@intRecordCount = Count(*)
FROM	@tblDataIO834Tables


/******************************************************
	Loop through all DataIO834 Tables
	and set the AdditionalInformation field	
******************************************************/
WHILE (@intRecordPosition <= @intRecordCount)
	BEGIN		
		SELECT	@nvcTableName	= TableName
		FROM	@tblDataIO834Tables
		WHERE	ProcessOrder = @intRecordPosition
		
		-- Update AdditionalInformation field dynamic SQL
		SET @nvcSQL = N'	UPDATE DO 
						SET		DO.[AdditionalInformation] = ''' + @nvarNewAdditionalInfo + '''
						FROM	' + @nvcTableName + ' DO 
						WHERE	mapJobID = ' + Cast(@intJobID as varchar) + ' 
						' + @nvarOptionalAndSQL
						
							
		If (@intPrintSQLOnly = 1)
			PRINT (@nvcSQL)
		ELSE	
			exec sp_executesql @nvcSQL
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2
				GOTO ERRORHANDLER
			END
		
		-- Increment Record Position
		SET	@intRecordPosition = @intRecordPosition + 1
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
			WHEN 1 THEN 'Error: There was a problem querying the list of DataIO834xxx tables'
			WHEN 2 THEN 'Error: There was a problem executing the dynamic SQL for updating DataIO834xxx tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN