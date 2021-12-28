-- EXEC DBA.StageToDBO

/*
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Sync_InsertUpdate_mapFieldRelations]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Sync_InsertUpdate_mapFieldRelations]
GO
*/


CREATE PROCEDURE [STAGE].[sp_Sync_InsertUpdate_mapFieldRelations]
	(
		@mapEmployersID		int, 
		@mapJobsID			int, 
		@SourceTableName	varchar(255), 
		@DestTableName		varchar(255), 
		@FieldName			varchar(255), 
		@DestFieldName		varchar(255), 
		@UpdateFlag			int, 
		@TriggerUpdateFlag	int,
		@NumericValue		int
	)


AS


/******************************************************************
Purpose :	This Proc will Insert mapFieldRelation data into new mapper region

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui	05/06/2006

History:	Richard W Collins	1/26/2009 
			Fixed issue with coding not updating existing job

Notes:		

Sample:

exec 	sp_Sync_InsertUpdate_mapFieldRelations	xxx, xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DELETE FROM mapFieldRelations
WHERE 	mapJobsID = @mapJobsID 


INSERT 	INTO [mapFieldRelations]
		(
		[mapEmployersID], 
		[mapJobsID], 
		[SourceTableName], 
		[DestTableName], 
		[FieldName], 
		[DestFieldName], 
		[UpdateFlag], 
		[TriggerUpdateFlag],
		[NumericValue]
		)
VALUES	(
		@mapEmployersID		,
		@mapJobsID			,
		@SourceTableName	,
		@DestTableName		,
		@FieldName			,
		@DestFieldName		,
		@UpdateFlag			,
		@TriggerUpdateFlag	,
		@NumericValue
		)

/*
IF NOT EXISTS(
				SELECT 	* 
				FROM 	mapFieldRelations 
				WHERE 	mapJobsID = @mapJobsID 
				AND 	SourceTableName = @SourceTableName 
				AND 	FieldName = @FieldName
				)
	BEGIN

		INSERT 	INTO [mapFieldRelations]
				(
				[mapEmployersID], 
				[mapJobsID], 
				[SourceTableName], 
				[DestTableName], 
				[FieldName], 
				[DestFieldName], 
				[UpdateFlag], 
				[TriggerUpdateFlag]
				)
		VALUES	(
				@mapEmployersID		,
				@mapJobsID			,
				@SourceTableName	,
				@DestTableName		,
				@FieldName			,
				@DestFieldName		,
				@UpdateFlag			,
				@TriggerUpdateFlag	
				)
	END
ELSE
	BEGIN
	
		UPDATE	mapFieldRelations
		SET		mapEmployersID		= @mapEmployersID	,
				mapJobsID			= @mapJobsID		,
				SourceTableName		= @SourceTableName	,
				DestTableName		= @DestTableName	,
				FieldName			= @FieldName		,
				DestFieldName		= @DestFieldName	,
				UpdateFlag			= @UpdateFlag		,
				TriggerUpdateFlag	= @TriggerUpdateFlag				
		WHERE	mapJobsID = @mapJobsID
		AND		SourceTableName = @SourceTableName
		AND		FieldName = @FieldName
		AND		(
					UpdateFlag				!= @UpdateFlag
				OR	TriggerUpdateFlag		!= @TriggerUpdateFlag
				)
	END
*/


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem with FieldName = ' + @FieldName
			ELSE 'Unknown Error!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

-- EXEC DBA.StageToDBO

