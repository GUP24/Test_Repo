CREATE PROCEDURE stage.sp_DM_AddFieldMap
(
	@intJobsID					int,
	@intDMTableID				int,
	@varInsertFieldName			varchar(255),
	@intColumnOrder				int,
	@intDMMapTypeID				int,
	@varSelectTableName			varchar(255) = null,
	@varSelectTableAlias		varchar(255) = null,
	@varSelectFieldName			varchar(255) = null,
	@varSelectConstant			varchar(255) = null,
	@varSelectSpecialFieldData	varchar(1000) = null
)

AS

/******************************************************************
Purpose :	This Proc will

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Jeremy Gannaway		12/03/2012		
			-Modified @varSelectSpecialFieldData to be a varchar(1000)
			 instead of a varchar(255) so that it matches the mapDMField
			 table layout.			 

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/********************************************************
Null The Fields that we don't use in the Database
********************************************************/
IF	@intDMMapTypeID = 1		-- Table / Field
	BEGIN
		SET		@varSelectConstant = NULL
		SET		@varSelectSpecialFieldData = NULL
	END
IF	@intDMMapTypeID = 2		-- NULL
	BEGIN
		SET		@varSelectTableName = NULL
		SET		@varSelectTableAlias = NULL
		SET		@varSelectFieldNAme = NULL
		SET		@varSelectConstant = NULL
		SET		@varSelectSpecialFieldData = NULL
	END		
IF	@intDMMapTypeID = 3		-- Constant
	BEGIN
		SET		@varSelectTableName = NULL
		SET		@varSelectTableAlias = NULL
		SET		@varSelectFieldNAme = NULL
		SET		@varSelectSpecialFieldData = NULL
	END		
IF	@intDMMapTypeID = 4		-- Special Data
	BEGIN
		SET		@varSelectTableName = NULL
		SET		@varSelectTableAlias = NULL
		SET		@varSelectFieldNAme = NULL
		SET		@varSelectConstant = NULL
	END
	
/*************************
Check to see if the Record Exists
*************************/
IF EXISTS (SELECT	mapDMTableID
			FROM	mapDMField
			WHERE	mapJobsID = @intJobsID
			AND		mapDMTableID = @intDMTableID
			AND		InsertFieldName = @varInsertFieldName)
	BEGIN	
		/**********************************
		Update the New Values for the
		**********************************/
		UPDATE	DMF
		SET		ColumnOrder = @intColumnOrder,
				mapDMMapTypeID = @intDMMapTypeID,
				SelectTableName = @varSelectTableName,
				SelectTableAlias = @varSelectTableAlias,
				SelectFieldName = @varSelectFieldName,
				SelectConstant = @varSelectConstant,
				SelectSpecialFieldData = @varSelectSpecialFieldData
		FROM	mapDMField DMF
		WHERE	mapJobsID = @intJobsID
		AND		mapDMTableID = @intDMTableID
		AND		InsertFieldName = @varInsertFieldName
	
	END

ELSE

	BEGIN	
		/**********************************
		Insert the New Values for the
		**********************************/	
		INSERT INTO [mapDMField] (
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
				[DataChangeDate])
		VALUES(
				@intJobsID,
				@intDMTableID,
				@varInsertFieldName,
				@intColumnOrder,
				@intDMMapTypeID,
				@varSelectTableName,
				@varSelectTableAlias,
				@varSelectFieldName,
				@varSelectConstant,
				@varSelectSpecialFieldData,
				GetDate())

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
