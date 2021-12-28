SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE [STAGE].[sp_util_AddLinkServer] (@intMapJobsID	int,
					@varDirection	varchar(3) = 'DEF',
					@varServerName varchar(255) OUTPUT,
					@varDatabaseName varchar(255) OUTPUT,
					@intCurrentDatabase int OUTPUT,
					@intServerAddressesID int OUTPUT)
					
/******************************************************************
Purpose :   This stored procedure will retrieve information for a LinkedServer
		AND Add the LinkedServer
		AND Add the Login for the Linked Server

Inputs  :	@intMapJobsID		Job ID   
		@varDirection		DEFAULT - Will Query to get the IN / OUT 
							for the Linked Server and 
							Link the Source or Dest
							based on the Direction in
							the record
					IN or OUT to get the Dest / Source Server
		@varServerName		var to Hold Server Name
		@varDatabaseName	var to Hold Database Name
		@intCurrentDatabase	Hold the Current Database Flag
			
Output:		@varServerName	
		@varDatabaseName
		@intCurrentDatabase	0 = Remote Database - Need to Link the Server
					1 = Local Database - DO NOT Link the Server
		@intServerAddressesID	ID of the Server that got linked

Returns :   	@intReturnStatus	0 = Fail
					1 = Success

Authors :	Hung Bui		Created		07/27/2001
		Christopher Richards	Modified	Combined the Get Linked Server Info, 
							and the Link Server into 1 SP.  This will 
							also return through var's the Server / Database
							needed to reference the linked server information
							Added the Default / IN / OUT Options
							
		Richard W Collins	Modified	06/25/2008
							Removed Linked Server capability for SQL 2005 environment
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varUserName		varchar(255)
DECLARE @varPassword		varchar(255)
DECLARE @intReturnStatus	int
DECLARE @intSourceServerID	int
DECLARE @intDestServerID	int

DECLARE @varMessage		varchar(255)


-- Set the Defaults
SET @intReturnStatus = 0

-- Get the Linked Server Information from mapJobs and mapServerAddresses
IF @varDirection = 'DEF'
BEGIN
	----------------------
	-- DEFAULT SERVER
	----------------------
	SELECT @varDirection = Direction,
		@intSourceServerID = SourceServerAddressID,
		@intDestServerID = DestServerAddressID
	FROM mapJobs
	WHERE mapJobsID = @intMapJobsID

	IF UPPER(LTRIM(RTRIM(@varDirection))) = 'IN'
		SET @intServerAddressesID = @intDestServerID
	ELSE
		SET @intServerAddressesID = @intSourceServerID
END
ELSE
BEGIN
	IF UPPER(@varDirection) = 'IN'
	BEGIN
		---------------------------------
		-- IN / DESTINATION SERVER
		---------------------------------
		SELECT @intServerAddressesID = DestServerAddressID
		FROM mapJobs
		WHERE mapJobsID = @intMapJobsID
	END
	ELSE
	BEGIN
		---------------------------------
		-- OUT / SOURCE SERVER
		---------------------------------
		SELECT @intServerAddressesID = SourceServerAddressID
		FROM mapJobs
		WHERE mapJobsID = @intMapJobsID
	END
END

-- Get the Server Information
SELECT @varServerName = LTRIM(RTRIM(Servername)), 
	@varDatabaseName = LTRIM(RTRIM(DatabaseName)), 
	@varUserName = LTRIM(RTRIM(UserName)), 
	@varPassword = LTRIM(RTRIM(Password)), 
	@intCurrentDatabase = LTRIM(RTRIM(CurrentDatabase))
FROM mapServerAddresses 
WHERE mapServerAddressesID = @intServerAddressesID


-- RWC Mods 6/25/2008
SET	@intCurrentDatabase = 1
-- End RWC Mods

IF @intCurrentDatabase = 0
BEGIN
	/**********************************************************
	******     LINK THE REMOTE SERVER     *********************
	**********************************************************/
	/*
	EXECUTE sp_dropserver @varServerName, 'DropLogins'

	-- PRINT 'After sp_dropserver ' + CONVERT(varchar(30), @intReturnStatus)

	EXECUTE @intReturnStatus = sp_addlinkedserver @varServerName, N'SQL Server'

	-- PRINT 'After sp_addlinkedserver ' + CONVERT(varchar(30), @intReturnStatus)

	EXECUTE @intReturnStatus = sp_addlinkedsrvlogin @varServerName, 'false', NULL, @varUserName, @varPassword    			

	-- PRINT 'After sp_addlinkedsrvlogin ' + CONVERT(varchar(30), @intReturnStatus)

	IF @intReturnStatus = 1
	BEGIN
		SET @varMessage = 'CANNOT add LinkedServer [' + @varServerName + '] for User [' + @varUserName + '] with Password [' + @varPassword + ']'

		RAISERROR(@varMessage, 16, 1) 

		RETURN @intReturnStatus
	END
	*/

	EXECUTE sp_utl_AddLinkServer @varServerName, @varUserName, @varPassword, 0
END


RETURN @intReturnStatus







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

EXEC DBA.StageToDbo
GO
