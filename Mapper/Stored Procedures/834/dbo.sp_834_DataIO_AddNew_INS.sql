CREATE PROCEDURE [stage].[sp_834_DataIO_AddNew_INS]
								(
								@intJobID 					as int,
								@varSQLMapperIDs			as varchar(4000),
								@varAdditionalInfoSource	as varchar(254),
								@varAdditionalInfoDest		as varchar(254),
								@varUpdateAdditionalInfoTo	as varchar(254) = '',
								@intPrintSQLOnly			as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will Add a new INS loop and all child loops for the MapperIDs via an SQL statement
			on a given 834 job ID and SQL statement to pull MapperIDs

Inputs  :   intJobID					- 	mapJobID
			@varSQLMapperIDs			-	Dynamic SQL which will select distinct MapperIDs to have new INS loops added (Complete with all child loops)
			@varAdditionalInfoSource	-	Value of AdditionalInformation field of the Source INS loops to copy from
			@varAdditionalInfoDest		-	Value of AdditionalInformation field of the New Destination INS loops.  This field will distinguish between
											the two INS loops for a given MapperID
											
		
Returns :   None

Authors	:	Bobby Viall				04/07/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE @intRecordCount				int
DECLARE @intRecordPosition			int
DECLARE @vcTableName				varchar(400)
DECLARE @vcFieldList				varchar(4000)
DECLARE @vcFieldValues				varchar(4000)
DECLARE	@nvcFieldList				nvarchar(2000)
DECLARE	@nvcFieldValues				nvarchar(2000)

DECLARE @nvcTableName				nvarchar(200)
DECLARE @nvcSQL						nvarchar(2000)

DECLARE @nvarAdditionalInfoSource	nvarchar(127)
DECLARE @nvarAdditionalInfoDest		nvarchar(127)
DECLARE @nvarUpdateAdditionalInfoTo	nvarchar(127)
DECLARE	@nvarSQLMapperIDs			nvarchar(2000)

DECLARE	@tblDataIO834Tables	table	(TableName varchar(100), ProcessOrder int identity (1,1))

SET NOCOUNT ON

/******************************************************
	Convert to NVarchar for sp_executesql		
******************************************************/
SET	@nvarAdditionalInfoSource	= CAST(@varAdditionalInfoSource as nvarchar(2000))
SET	@nvarAdditionalInfoDest		= CAST(@varAdditionalInfoDest as nvarchar(2000))
SET	@nvarUpdateAdditionalInfoTo	= CAST(@varUpdateAdditionalInfoTo as nvarchar(2000))
SET	@nvarSQLMapperIDs			= CAST(@varSQLMapperIDs as nvarchar(2000))

/******************************************************
	Create a temp table to hold all MapperIDs		
******************************************************/
CREATE TABLE	#MemberIDs
(	
	MID uniqueidentifier
)

SET	@nvcSQL = N'
	Insert INTO	#MemberIDs (MID)
	
	' + @nvarSQLMapperIDs
	
If (@intPrintSQLOnly = 1)
	PRINT (@nvcSQL)
ELSE	
	EXEC sp_executesql @nvcSQL
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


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
		SET @intError = 2
		GOTO ERRORHANDLER
	END

-- Add single quotes to AdditionalInformation value
SET	@varAdditionalInfoDest	= '''' + @varAdditionalInfoDest + ''''


/*******************************************************************************
	Set up record count (total records) and record position (current record)
*******************************************************************************/
SET		@intRecordPosition	=	1

SELECT	@intRecordCount = Count(*)
FROM	@tblDataIO834Tables


/******************************************************
	Loop through all DataIO834 Tables
	and set the AdditionalInformation field 	
******************************************************/
WHILE (@intRecordPosition <= @intRecordCount)
	BEGIN		
		SELECT	@vcTableName	= TableName
		FROM	@tblDataIO834Tables
		WHERE	ProcessOrder	= @intRecordPosition
		
		-- Retrieve field value list for the table substituting AdditionalInformation value
		EXEC sp_br_ReturnFieldList		@vcTableName, 1, @vcFieldValues OUTPUT, 'AdditionalInformation', @varAdditionalInfoDest
		
		-- Convert all varchar to nvarchar		
		SET	@nvcTableName = Cast(@vcTableName as nvarchar(2000))
		SET	@nvcFieldValues = Cast(@vcFieldValues as nvarchar(2000))		
		
		-- Update AdditionalInformation field dynamic SQL
		SET @nvcSQL = N'	INSERT INTO ' + @nvcTableName + '
								SELECT	' + @nvcFieldValues + ' 
								FROM ' + @nvcTableName + ' DO 
								JOIN 	#MemberIDs M  
									ON	DO.[MemberID] = M.[MID]
								WHERE	DO.[mapJobID] = ' + Cast(@intJobID as varchar) + ' 
									AND	DO.[AdditionalInformation] = ''' + @varAdditionalInfoSource + ''''
						
							
		If (@intPrintSQLOnly = 1)
			PRINT (@nvcSQL)
		ELSE	
			EXEC sp_executesql @nvcSQL

		IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
		
						
		-- Update Source Additionalnfo field to a new value (optional) to mark it as having a duplicate INS
		-- Update AdditionalInformation field dynamic SQL\
		IF (@varUpdateAdditionalInfoTo != '')
		BEGIN
			SET @nvcSQL = N'	UPDATE	DO
							SET		AdditionalInformation =	''' + @nvarUpdateAdditionalInfoTo + '''
							FROM 	' + @nvcTableName + ' DO 
							JOIN 	#MemberIDs M  
								ON	DO.[MemberID] = M.[MID]
							WHERE	DO.[mapJobID] = ' + Cast(@intJobID as varchar) + ' 
								AND	DO.[AdditionalInformation] = ''' + @varAdditionalInfoSource + ''''
		
			If (@intPrintSQLOnly = 1)
				PRINT (@nvcSQL)
			ELSE	
				EXEC sp_executesql @nvcSQL
			
				
			IF @@ERROR != 0 
			BEGIN
				SET @intError = 4
				GOTO ERRORHANDLER
			END
		END		

		
		-- Increment Record Position
		SET	@intRecordPosition = @intRecordPosition + 1
	END


DROP Table #MemberIDs

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	
	
RETURN


ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Populating the temp table for MapperIDs'
			WHEN 2 THEN 'Error There was a Problem Querying the list of DataIO834xxx Tables'
			WHEN 3 THEN 'Error There was a Problem Executing the dynamic SQL for updating DataIO834xxx Tables'
			WHEN 4 THEN 'Error There was a Problem Executing the dynamic SQL for updating DataIO834xxx AdditionalInfo fields'
			WHEN 5 THEN 'Error There was a Problem Dropping the #MemberIDs table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN