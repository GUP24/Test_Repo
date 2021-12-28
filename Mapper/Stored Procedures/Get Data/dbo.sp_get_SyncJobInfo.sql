SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_SyncJobInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_SyncJobInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_SyncJobInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_SyncJobInfo]
	@iEmpID	int,
	@iJobID	int

/******************************************************************
Purpose :   This stored procedure will retrieve information needed to use in BASyncJob.DLL

Inputs  :	@intmapJobsID	Job ID   

Returns :   None

Authors :	Thuy Bui		Created		09/01/2005
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @vcDirection 		varchar(3)
DECLARE @intSourceServerID 	int
DECLARE @intDestServerID 	int
DECLARE @intServerID 		int

DECLARE @intmapConfigID		int
DECLARE @intTestMode		int
DECLARE @intNextYearMode	int
DECLARE @intTrackChanges	int

DECLARE	@vcServerName		varchar(50)
DECLARE	@vcDatabaseName		varchar(50)
DECLARE	@vcUserName			varchar(50)
DECLARE	@vcPassword			varchar(50)
DECLARE	@vcFileDirectory	varchar(1500)

DECLARE	@bCurrentDatabase	bit


/*
DECLARE @iEmpID	int,
		@iJobID	int

SELECT	@iEmpID	= xxx,
		@iJobID	= xxx
*/


SELECT 	@vcFileDirectory = [FileDirectory]
FROM 	mapFileLoadLocations 
WHERE 	mapJobsID = @iJobID


--	Job preferences
SELECT 	@intmapConfigID		=	mapConfigID,
		@intTestMode 		= 	TestMode, 
		@intNextYearMode 	= 	NextYearMode,
		@intTrackChanges 	= 	OutBoundChangesOnly
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @iJobID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


-- 	Get the Linked Server Information from mapJobs and mapServerAddresses
SELECT 	@vcDirection 		= Direction,
		@intSourceServerID 	= SourceServerAddressID,
		@intDestServerID 	= DestServerAddressID
FROM 	mapJobs
WHERE 	mapJobsID = @iJobID

IF UPPER(LTRIM(RTRIM(@vcDirection))) = 'IN'
	SET @intServerID = @intDestServerID
ELSE
	SET @intServerID = @intSourceServerID

SELECT 	@vcServerName		=	[ServerName],
		@vcDatabaseName		=	[DatabaseName],
		@vcUserName			=	[UserName],
		@vcPassword			=	[Password],
		@bCurrentDatabase	=	[CurrentDatabase]
FROM 	mapServerAddresses 
WHERE 	mapServerAddressesID = @intServerID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


DECLARE	@vcSyncPayCycle	varchar(255)
DECLARE	@iSyncPayCycle	int

EXEC	sp_mapGetDBRegValue @iEmpID, 
							@iJobID, 
							'SyncPayCycle',  	
							@vcSyncPayCycle OUTPUT

SET @vcSyncPayCycle = ISNULL(@vcSyncPayCycle, '0')

SET @iSyncPayCycle = CAST(@vcSyncPayCycle AS int)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


DECLARE	@vcUpdateUserIDPassword	varchar(255)
DECLARE	@iUpdateUserIDPassword	int

EXEC	sp_mapGetDBRegValue @iEmpID, 
							@iJobID, 
							'UpdateUserIDPassword',  	
							@vcUpdateUserIDPassword OUTPUT

SET @vcUpdateUserIDPassword = ISNULL(@vcUpdateUserIDPassword, '0')

SET @iUpdateUserIDPassword = CAST(@vcUpdateUserIDPassword AS int)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


SELECT
		[mapConfigID]			=	@intmapConfigID,
		[TestMode]				=	@intTestMode,
		[NextYearMode]			=	@intNextYearMode,
		[OutBoundChangesOnly]	=	@intTrackChanges,
		[ServerName]			=	@vcServerName,
		[DatabaseName]			=	@vcDatabaseName,
		[UserName]				=	@vcUserName,
		[Password]				=	@vcPassword,
		[CurrentDatabase]		=	@bCurrentDatabase,
		[SyncPayCycle]			=	@iSyncPayCycle,
		[UpdateUserIDPassword]	=	@iUpdateUserIDPassword,
		[FileDirectory]			=	@vcFileDirectory


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem getting job preference information.'
			WHEN 2 THEN 'Error There was a Problem getting linked server information.'
			WHEN 3 THEN 'Error There was a Problem getting SyncPayCycle information.'
			WHEN 4 THEN 'Error There was a Problem getting UpdateUserIDPassword information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

