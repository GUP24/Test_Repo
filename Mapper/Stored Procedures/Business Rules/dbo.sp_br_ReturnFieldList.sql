create procedure stage.sp_br_ReturnFieldList
								(
								@vcTableName			as varchar(100),
								@intFieldValues 		as int = 0,
								@varFieldList 			as varchar(2000) OUTPUT,
								@varOverrideField1 		as varchar(200) = '',
								@varOverrideFieldValue1 as varchar(200) = '',
								@varOverrideField2 		as varchar(200) = '',
								@varOverrideFieldValue2 as varchar(200) = '',
								@varOverrideField3 		as varchar(200) = '',
								@varOverrideFieldValue3 as varchar(200) = '',
								@varOverrideField4 		as varchar(200) = '',
								@varOverrideFieldValue4 as varchar(200) = '',
								@intPrintSQLOnly		as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will return a field list from a given table name to be used in
			an insert statement.

Inputs  :   @nvcTableName			-	Table Name
			@intFieldValues			-	0 = Sent the FieldNameList
										1 = Sent the FieldValues
			@varOverrideField1		-	If present will provide the Name of the Field to override with varOverrideField1Value 
										(only used when @intFieldValues = 1)
			@varOverrideFieldValue1	-	If present will provide the Value to write in the varOverrideField1Value
										(only used when @intFieldValues = 1)
			.
			.
			.
			
		
Returns :   @varFieldList			- 	String holding the FieldList or FieldValuesList

Authors	:	Richard W Collins		07/20/2005

History:	

Notes:		

Sample:

exec 		sp_br_ReturnFieldList	468, 'NewINS' 
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE @intRecordCount				int
DECLARE @intRecordPosition			int
DECLARE @vcFieldName				varchar(200)
DECLARE @nvcTableName				nvarchar(100)
DECLARE @nvcSQL						nvarchar(2000)
DECLARE	@nvarOverrideField1  		nvarchar(100)
DECLARE	@nvarOverrideField2  		nvarchar(100)
DECLARE	@nvarOverrideField3  		nvarchar(100)
DECLARE	@nvarOverrideField4  		nvarchar(100)
DECLARE	@nvarOverrideFieldValue1  	nvarchar(100)
DECLARE	@nvarOverrideFieldValue2  	nvarchar(100)
DECLARE	@nvarOverrideFieldValue3  	nvarchar(100)
DECLARE	@nvarOverrideFieldValue4  	nvarchar(100)

CREATE TABLE	#tblDataOut834Fields(
										FieldName 			varchar(100),
										ProcessOrder		int identity (1,1)
									)

/*
	
	DECLARE @vcTableName				varchar(100)
	DECLARE @intFieldValues 			int
	DECLARE	@varFieldList				varchar(2000)
	DECLARE @varOverrideField1 			varchar(200)
	DECLARE @varOverrideFieldValue1 	varchar(200)
	DECLARE @varOverrideField2 			varchar(200)
	DECLARE @varOverrideFieldValue2 	varchar(200)
	DECLARE @varOverrideField3 			varchar(200)
	DECLARE @varOverrideFieldValue3 	varchar(200)
	DECLARE @varOverrideField4 			varchar(200)
	DECLARE @varOverrideFieldValue4 	varchar(200)
	DECLARE	@intPrintSQLOnly			int
	
	SET 	@vcTableName 				= 'DataOut834INS'
	SET 	@intFieldValues 			= 0
	
	SET 	@varOverrideField1 			= 'AdditionalInformation'
	SET 	@varOverrideFieldValue1 	= '''AdditionalInformation'''
	SET 	@varOverrideField2 			= ''
	SET 	@varOverrideFieldValue2 	= ''
	SET 	@varOverrideField3 			= ''
	SET 	@varOverrideFieldValue3 	= ''
	SET 	@varOverrideField4 			= ''
	SET 	@varOverrideFieldValue4 	= ''
	SET		@intPrintSQLOnly			= 0
	
*/

SET NOCOUNT ON

-- Convert all varchar to nvarchar
SET	@varFieldList = ''
SET @nvcTableName = Cast(@vcTableName as nvarchar)

SET @nvarOverrideField1 = Cast(@varOverrideField1 as nvarchar)
SET @nvarOverrideField2 = Cast(@varOverrideField2 as nvarchar)
SET @nvarOverrideField3 = Cast(@varOverrideField3 as nvarchar)
SET @nvarOverrideField4 = Cast(@varOverrideField4 as nvarchar)

SET @nvarOverrideFieldValue1 = Cast(@varOverrideFieldValue1 as nvarchar)
SET @nvarOverrideFieldValue2 = Cast(@varOverrideFieldValue2 as nvarchar)
SET @nvarOverrideFieldValue3 = Cast(@varOverrideFieldValue3 as nvarchar)
SET @nvarOverrideFieldValue4 = Cast(@varOverrideFieldValue4 as nvarchar)


/******************************************************

	Load table variable with DataOut834 Field names
		
******************************************************/
/*
SET	@nvcSQL = N'
	INSERT INTO	#tblDataOut834Fields (FieldName)
	SELECT CASE name
	WHEN ''RecordID'' THEN char(9) + ''--['' + name + ''],''
	WHEN ''ActionFlag'' THEN char(9) + ''['' + name + '']''
		ELSE char(9) + ''['' + name + ''],''
	END
	FROM 	syscolumns 
	WHERE 	id = object_id(N''[dbo].[' + @nvcTableName + ']'') 
	AND 	OBJECTPROPERTY(id, N''IsTable'') = 1
	ORDER BY
	colorder '
*/

SET	@nvcSQL = N'
	INSERT INTO	#tblDataOut834Fields (FieldName)
	SELECT name
	FROM 	sys.columns 
	WHERE 	object_id = object_id(N''[dbo].[' + @nvcTableName + ']'') 
	AND 	OBJECTPROPERTY(object_id, N''IsTable'') = 1
	AND		name != ''RecordID''
	ORDER BY
	column_id '

	
If (@intPrintSQLOnly = 1)
	PRINT (@nvcSQL)
ELSE	
	exec sp_executesql @nvcSQL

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
FROM	#tblDataOut834Fields


/******************************************************

	Loop through all DataOut834 Tables
	and set the AdditionalInformation field 
	
******************************************************/

WHILE (@intRecordPosition <= @intRecordCount)
	BEGIN
		
		SELECT	@vcFieldName	= FieldName
		FROM	#tblDataOut834Fields
		WHERE	ProcessOrder = @intRecordPosition
		
		
		IF (@intFieldValues = 1)
		BEGIN
			If(@varOverrideField1 = @vcFieldName)
				SET @varFieldList = @varFieldList + @varOverrideFieldValue1 
			ELSE If(@varOverrideField2 = @vcFieldName)
				SET @varFieldList = @varFieldList + @varOverrideFieldValue2
			ELSE If(@varOverrideField3 = @vcFieldName)
				SET @varFieldList = @varFieldList + @varOverrideFieldValue3
			ELSE If(@varOverrideField4 = @vcFieldName)
				SET @varFieldList = @varFieldList + @varOverrideFieldValue4
			ELSE	
				SET @varFieldList = @varFieldList + @vcFieldName
		END			 
		ELSE
		BEGIN
			SET @varFieldList = @varFieldList + @vcFieldName
		END

			 
	
			
		IF (@intRecordPosition < @intRecordCount)
			SET @varFieldList = @varFieldList + ', '
			
							
		
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 2
			GOTO ERRORHANDLER
		END
		
		-- Increment Record Position
		SET	@intRecordPosition = @intRecordPosition + 1
	END

If (@intPrintSQLOnly = 1)
	PRINT (@varFieldList)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

DROP Table #tblDataOut834Fields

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


go
dba.stagetodbo
go
