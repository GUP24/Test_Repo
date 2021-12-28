CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDMField
								(
	@mapJobsID					int, 
	@mapDMTableID				int, 
	@InsertFieldName			varchar(255), 
	@ColumnOrder				int, 
	@mapDMMapTypeID				int, 
	@SelectTableName			varchar(255), 
	@SelectTableAlias			varchar(255), 
	@SelectFieldName			varchar(255), 
	@SelectConstant				varchar(255), 
	@SelectSpecialFieldData		varchar(MAX), 
	@DataChangeDate				smalldatetime
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	
			Scott Powell		11/15/2016
			QC206665, QC206666, QC206667 increase size of special field data as statements exceeding current
			size of 1000. 

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF NOT EXISTS(SELECT mapJobsID FROM mapDMField WHERE mapJobsID = @mapJobsID AND mapDMTableID = @mapDMTableID AND InsertFieldName = @InsertFieldName)
	BEGIN

		INSERT INTO [mapDMField](
			[mapJobsID], 
			[mapDMTableID], 
			[InsertFieldName], 
			[ColumnOrder], 
			[mapDMMapTypeID], 
			[SelectTableName], 
			[SelectTableAlias], 
			[SelectFieldName], 
			[SelectConstant], 
			[SelectSpecialFieldData], 
			[DataChangeDate]
			)
		VALUES(
			@mapJobsID					,
			@mapDMTableID				,
			@InsertFieldName			,
			@ColumnOrder				,
			@mapDMMapTypeID				,
			@SelectTableName			,
			@SelectTableAlias			,
			@SelectFieldName			,
			@SelectConstant				,
			@SelectSpecialFieldData		,
			@DataChangeDate
			)

	END
ELSE
	BEGIN
	
		--UPDATE
		UPDATE	mapDMField
		SET		ColumnOrder 			= @ColumnOrder,
				mapDMMapTypeID 			= @mapDMMapTypeID,
				SelectTableName 		= @SelectTableName,
				SelectTableAlias 		= @SelectTableAlias,
				SelectFieldName 		= @SelectFieldName,
				SelectConstant 			= @SelectConstant,
				SelectSpecialFieldData 	= @SelectSpecialFieldData,
				DataChangeDate 			= @DataChangeDate
		WHERE	mapJobsID = @mapJobsID
		AND		mapDMTableID = @mapDMTableID
		AND		InsertFieldName = @InsertFieldName
		AND		(
					ISNULL(ColumnOrder,-99) 			!= ISNULL(@ColumnOrder,-99)
				OR	ISNULL(mapDMMapTypeID,-99) 			!= ISNULL(@mapDMMapTypeID,-99)
				OR	ISNULL(SelectTableName,'') 			!= ISNULL(@SelectTableName,'')
				OR	ISNULL(SelectTableAlias,'') 		!= ISNULL(@SelectTableAlias,'')
				OR	ISNULL(SelectFieldName,'') 			!= ISNULL(@SelectFieldName,'')
				OR	ISNULL(SelectConstant,'') 			!= ISNULL(@SelectConstant,'')
				OR	ISNULL(SelectSpecialFieldData,'') 	!= ISNULL(@SelectSpecialFieldData,'')
				)
	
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
