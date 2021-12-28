CREATE PROCEDURE [Stage].[sp_834_AddNew_INS]
								(
								@intJobsID 	as int,
								@varSQLMapperIDs as varchar(4000),
								@varAdditionalInfoSource as varchar(254),
								@varAdditionalInfoDest as varchar(254),
								@varUpdateAdditionalInfoTo as varchar(254) = '',
								@intPrintSQLOnly   as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will Add a new INS loop and all child loops for the MapperIDs via an SQL statement
			on a given 834 job ID and SQL statement to pull MapperIDs

Inputs  :   intJobsID					- 	mapJobsID
			@varSQLMapperIDs			-	Dynamic SQL which will select distinct MapperIDs to have new INS loops added (Complete with all child loops)
			@varAdditionalInfoSource	-	Value of AdditionalInformation field of the Source INS loops to copy from
			@varAdditionalInfoDest		-	Value of AdditionalInformation field of the New Destination INS loops.  This field will distinguish between
											the two INS loops for a given MapperID
											
		
Returns :   None

Authors	:	Richard W Collins		07/20/2005

History:	

Notes:		

Sample:

exec 		sp_834_AddNew_INS	xxx, 'SELECT DISTINCT MapperID from DataOut834INS where mapJobsID = 438 and INS02_Individual_Relat_Code = 'Y' ',
								'OriginalINS','NewINS'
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

DECLARE	@tblDataOut834Tables	table	(
										TableName 			varchar(100),
										ProcessOrder		int identity (1,1)
									)

/*
	
	DECLARE @intJobsID					int
	DECLARE @varSQLMapperIDs 			varchar(2000)
	DECLARE @varAdditionalInfoSource 	varchar(254)
	DECLARE @varAdditionalInfoDest 		varchar(254)
	DECLARE @varUpdateAdditionalInfoTo	nvarchar(254)
	DECLARE @intPrintSQLOnly 			int
	
	SET 	@intJobsID 					= xxx
	SET 	@varSQLMapperIDs 			= 'SELECT DISTINCT MapperID from DataOut834INS where mapJobsID = 438 and INS02_Individual_Relat_Code = 'Y' '
	SET 	@varAdditionalInfoSource 	= 'OriginalINS'
	SET 	@varAdditionalInfoDest 		= 'NewINS'
	SET 	@varUpdateAdditionalInfoTo 	= ''
	SET		@intPrintSQLOnly			= 1

	
*/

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
CREATE TABLE	#MapperIDs
(	
	MID uniqueidentifier
)

SET	@nvcSQL = N'
	Insert INTO	#MapperIDs (MID)
	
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
		SET @intError = 2
		GOTO ERRORHANDLER
	END

-- Add single quotes to AdditionalInformation value
SET	@varAdditionalInfoDest	= '''' + @varAdditionalInfoDest + ''''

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
		
		SELECT	@vcTableName	= TableName
		FROM	@tblDataOut834Tables
		WHERE	ProcessOrder = @intRecordPosition
		
		-- Retrieve field value list for the table substituting AdditionalInformation value
		EXEC sp_br_ReturnFieldList @vcTableName,1,@vcFieldValues OUTPUT, 'AdditionalInformation',@varAdditionalInfoDest
		
		-- Convert all varchar to nvarchar
		
		SET	@nvcTableName = Cast(@vcTableName as nvarchar(2000))
		SET	@nvcFieldValues = Cast(@vcFieldValues as nvarchar(2000))
		
		
		-- Update AdditionalInformation field dynamic SQL
		SET @nvcSQL = N'	Insert Into ' + @nvcTableName + '
							SELECT	' + @nvcFieldValues + ' 
							FROM ' + @nvcTableName + ' DO 
							JOIN 	#MapperIDs M  On DO.[MapperID] = M.[MID]
							WHERE	mapJobsID = ' + Cast(@intJobsID as varchar) + ' 
							AND		AdditionalInformation = ''' + @varAdditionalInfoSource + ''''
						
							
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
							JOIN 	#MapperIDs M  On DO.[MapperID] = M.[MID]
							WHERE	mapJobsID = ' + Cast(@intJobsID as varchar) + ' 
							AND		AdditionalInformation = ''' + @varAdditionalInfoSource + ''''
		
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


DROP Table #MapperIDs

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
			WHEN 2 THEN 'Error There was a Problem Querying the list of DataOut834xxx Tables'
			WHEN 3 THEN 'Error There was a Problem Executing the dynamic SQL for updating DataOut834xxx Tables'
			WHEN 4 THEN 'Error There was a Problem Executing the dynamic SQL for updating DataOut834xxx AdditionalInfo fields'
			WHEN 5 THEN 'Error There was a Problem Dropping the #MapperIDs table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


