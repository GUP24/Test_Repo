CREATE PROCEDURE [Stage].[sp_834_MarkAdditionalInfo]
								(
								@intJobsID 	as int,
								@varNewAdditionalInfo as varchar(254),
								@varOptionalAndSQL as varchar(2000) = '',
								@intPrintSQLOnly   as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will update all AdditionalInformation fields for all records
			on a given 834 job ID  (Optional - restricted by "AND SQL" ( [AND INS02 = 'Y'] for example)

Inputs  :   intJobsID				- 	mapJobsID
			varNewAdditionalInfo	-	Value to update AdditionalInformation
			varOptionalAndSQL		-	AND Statement to further restrict update of AdditionalInformation
		
Returns :   None

Authors	:	Richard W Collins		07/15/2005

History:	

Notes:		

Sample:

exec 		sp_834_MarkAdditionalInfo	468, 'NewINS' 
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



DECLARE	@tblDataOut834Tables	table	(
										TableName 			varchar(100),
										ProcessOrder		int identity (1,1)
									)

/*
	
	DECLARE @intJobsID			int
	DECLARE @varNewAdditionalInfo 	varchar(2000)
	DECLARE @varOptionalAndSQL 	varchar(2000)
	
	SET 	@intJobsID 				= xxx
	SET 	@varNewAdditionalInfo 	= '??'
	SET 	@varOptionalAndSQL 		= ''
	
*/

SET NOCOUNT ON

SET @nvarNewAdditionalInfo = Cast(@varNewAdditionalInfo as nvarchar)
SET @nvarOptionalAndSQL = Cast(@varOptionalAndSQL as nvarchar)
/******************************************************

	Load table variable with DataOut834 Table names
		
******************************************************/

INSERT INTO	@tblDataOut834Tables (TableName)
SELECT	Distinct T.TableName
FROM   	mapLoop L
		INNER JOIN mapJobsLoop JL 		ON L.mapLoopID = JL.mapLoopID
		INNER JOIN mapLoopSegment LS 	ON L.mapLoopID = LS.mapLoopID
		INNER JOIN mapSegment	  S  	ON LS.mapSegmentID  = S.mapSegmentID
		INNER JOIN mapTables	  T  	ON T.mapTablesID  = S.mapTablesID
		INNER JOIN mapJobsSegment JS 	ON 	JL.mapJobsID 	= JS.mapJobsID
										AND	JS.mapSegmentID = S.mapSegmentID
						
WHERE	JS.[mapJobsID] 		= 	@intJobsID
AND		JS.[ActiveSegment]  = 	1
AND		JL.[mapLoopID] 		>= 	8
AND		JL.[mapLoopID]		<=	19



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/******************************************************
	Set up record count (total records) and record position (current record)
******************************************************/

SET		@intRecordPosition	=	1

SELECT	@intRecordCount = Count(*)
FROM	@tblDataOut834Tables


/******************************************************

	Loop through all DataOut834 Tables
	and set the AdditionalInformation field 
	
******************************************************/

WHILE (@intRecordPosition <= @intRecordCount)
	BEGIN
		
		SELECT	@nvcTableName	= TableName
		FROM	@tblDataOut834Tables
		WHERE	ProcessOrder = @intRecordPosition
		
		-- Update AdditionalInformation field dynamic SQL
		SET @nvcSQL = N'	UPDATE DO 
						SET		DO.[AdditionalInformation] = ''' + @nvarNewAdditionalInfo + '''
						FROM	' + @nvcTableName + ' DO 
						WHERE	mapJobsID = ' + Cast(@intJobsID as varchar) + ' 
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
			WHEN 1 THEN 'Error There was a Problem Querying the list of DataOut834xxx Tables'
			WHEN 2 THEN 'Error There was a Problem Executing the dynamic SQL for updating DataOut834xxx Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
