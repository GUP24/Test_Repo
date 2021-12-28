   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Migrate_Mapper_eeScheduler_Tables_50]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Migrate_Mapper_eeScheduler_Tables_50]
GO



CREATE PROCEDURE dbo.sp_Migrate_Mapper_eeScheduler_Tables_50
								(
								@vcSourceLS	AS varchar(500) = '[Mapper_45_20030414].[dbo].'
								)


AS


/******************************************************************
Purpose :	This Proc will transfer data from the following table in
			old production DB to new production DB for Mapper. It should
			be run on the new production DB.
			

Inputs  :   @vcSourceLS
		
Returns :   None

Authors	:	Hung Bui				04/18/2003

History:	

Notes:		

Sample:

exec 	sp_Migrate_Mapper_eeScheduler_Tables_50 '[Mapper_45_20030414].[dbo].'
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(4000)
DECLARE	@vcTableName	varchar(255)

/*
DECLARE	@vcSourceLS		AS varchar(500)
SET		@vcSourceLS		= '[Mapper_45_20030414].[dbo].'
*/

IF LEN(ISNULL(@vcSourceLS, '')) = 0 RETURN


-- mapFileLoadLog
SET @vcTableName = 'mapFileLoadLog'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


-- mapJobsQueue
SET @vcTableName = 'mapJobsQueue'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END



-- mapJobsSendDate
SET @vcTableName = 'mapJobsSendDate'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


-- mapScheduleTables
SET @vcTableName = 'mapScheduleTables'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


-- mapJobsSendDate
SET @vcTableName = 'mapJobsSendDate'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


-- mapJobsLog
SET @vcTableName = 'mapJobsLog'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


-- mapLogChanges
SET @vcTableName = 'mapLogChanges'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


-- mapLogChangesHistory
SET @vcTableName = 'mapLogChangesHistory'

-- Clean out old data
SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)

-- Migrate data
SET @vcSQL = 
	'
	INSERT 	INTO ' + @vcTableName + '
	SELECT	*
	FROM	' + @vcSourceLS + @vcTableName

PRINT @vcSQL
--EXEC (@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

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
			WHEN 1 THEN 'Error There was a Problem Migrating the mapFileLoadLog Table.'
			WHEN 2 THEN 'Error There was a Problem Migrating the mapJobsQueue Table.'
			WHEN 3 THEN 'Error There was a Problem Truncating the mapJobsSendDate Table.'
			WHEN 4 THEN 'Error There was a Problem Migrating the mapScheduleTables Table.'
			WHEN 5 THEN 'Error There was a Problem Migrating the mapJobsSendDate Table.'
			WHEN 6 THEN 'Error There was a Problem Migrating the mapJobsLog Table.'
			WHEN 7 THEN 'Error There was a Problem Migrating the mapLogChanges Table.'
			WHEN 8 THEN 'Error There was a Problem Migrating the mapLogChangesHistory Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

