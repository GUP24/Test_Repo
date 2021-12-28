CREATE PROCEDURE stage.sp_Sync_InsertUpdate_map834Conversion
								(
	@map834ConversionID		int, 
	@mapJobsID				int, 
	@mapSegmentID			int, 
	@OverrideDefault		tinyint, 
	@TableName				varchar(50), 
	@ColumnName				varchar(50), 
	@MethodType				int, 
	@CodeValue				varchar(50), 
	@DecodeValue			varchar(50), 
	@AdditionalClause		varchar(2000)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF NOT EXISTS(SELECT * FROM map834Conversion WHERE mapJobsID = @mapJobsID AND mapSegmentID = @mapSegmentID AND TableName = @TableName AND ColumnName = @ColumnName AND CodeValue = @CodeValue AND ISNULL(AdditionalClause,'') = ISNULL(@AdditionalClause,''))
	BEGIN

		INSERT INTO [map834Conversion](
			--[map834ConversionID], 
			[mapJobsID], 
			[mapSegmentID], 
			[OverrideDefault], 
			[TableName], 
			[ColumnName], 
			[MethodType], 
			[CodeValue], 
			[DecodeValue], 
			[AdditionalClause]
			)
		VALUES(
			--@map834ConversionID		,
			@mapJobsID				,
			@mapSegmentID			,
			@OverrideDefault		,
			@TableName				,
			@ColumnName				,
			@MethodType				,
			@CodeValue				,
			@DecodeValue			,
			@AdditionalClause
			)
	END
ELSE
	BEGIN
	
		--Update
		UPDATE	map834Conversion
		SET		OverrideDefault = @OverrideDefault,
				MethodType = @MethodType,
				DecodeValue = @DecodeValue
		WHERE	mapJobsID = @mapJobsID
		AND		mapSegmentID = @mapSegmentID
		AND		TableName = @TableName
		AND		ColumnName = @ColumnName
		AND 	CodeValue = @CodeValue
		AND		ISNULL(AdditionalClause,'') = ISNULL(@AdditionalClause,'')
		AND		(
					OverrideDefault != @OverrideDefault
				OR	MethodType != @MethodType
				OR	DecodeValue != DecodeValue
				)
	END
	
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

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
