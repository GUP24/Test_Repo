CREATE PROCEDURE stage.[sp_utl_AddLinkServer]
	@vcServerName	varchar(255),
	@vcUserName		varchar(30),
	@vcPassword		varchar(30),
	@bDrop		bit = 0

/******************************************************************
Purpose :   This stored procedure add an SQL LinkedServer
		It will:
			1) Add an SQL LinkedServer
				
			2) Add a login to an SQL Linked Server

Inputs  :		@vcServerName	SQL Server Name
		@vcUserName		User ID
		@vcPassword		User Password

Returns :   @ReturnStatus

Authors :	Hung Bui		Created		07/27/2001
		Hung Bui		Modified	08/03/2001
					Added more logics and error trapping
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iRC		int
DECLARE @intErrNo		int

DECLARE @vcMsg		varchar(255)

SET @iRC = 0
SET @intErrNo = 0

SET @vcServerName = LTRIM(RTRIM(@vcServerName))
SET @vcUserName = LTRIM(RTRIM(@vcUserName))
SET @vcPassword = LTRIM(RTRIM(@vcPassword))

-- CHECK IF REQUESTED SERVER(S) EXIST
-- Not already exists
IF NOT EXISTS (SELECT * 
		FROM sys.servers
		WHERE (@vcServerName IS NULL OR name = @vcServerName))
	BEGIN
		-- PRINT 'Adding ' + @vcServerName

		-- Add MS SQL LinkedServer
		EXECUTE @iRC = sp_addlinkedserver @vcServerName, N'SQL Server'

		IF @iRC = 0
			BEGIN
				-- Add MS SQL LinkedServer Login
				EXECUTE @iRC = sp_addlinkedsrvlogin @vcServerName, 'false', NULL, @vcUserName, @vcPassword    			

				IF @iRC = 1
					BEGIN
						SET @intErrNo = 1

						GOTO ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				SET @intErrNo = 2

				GOTO ERRORHANDLER
			END
	END
ELSE
	BEGIN
		-- Only drop LinkedServer if required
		IF @bDrop = 1
			BEGIN
				-- PRINT 'Drop & Add ' + @vcServerName

				EXECUTE @iRC = sp_dropserver @vcServerName, 'droplogins'
		
				IF @iRC = 0
					BEGIN
						-- Add MS SQL LinkedServer
						EXECUTE @iRC = sp_addlinkedserver @vcServerName, N'SQL Server'

						IF @iRC = 0
							BEGIN
								-- Add MS SQL LinkedServer Login
								EXECUTE @iRC = sp_addlinkedsrvlogin @vcServerName, 'false', NULL, @vcUserName, @vcPassword    			

								IF @iRC = 1
									BEGIN
										SET @intErrNo = 1
	
										GOTO ERRORHANDLER
									END
							END
						ELSE
							BEGIN
								SET @intErrNo = 2

								GOTO ERRORHANDLER
							END
						END
				ELSE
					BEGIN
						SET @intErrNo = 3

						GOTO ERRORHANDLER
					END
		
			END
	END

RETURN @intErrNo

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @intErrNo
			WHEN 1 THEN 'CANNOT add Login for User [' + @vcUserName + '] with Password [' + @vcPassword + ']'

			WHEN 2 THEN 'CANNOT add LinkedServer [' + @vcServerName + ']'

			WHEN 3 THEN 'CANNOT drop LinkedServer [' + @vcServerName + ']'

			ELSE 'Unknown error occured.'
		END


		RAISERROR(@vcMsg, 16, 1) 

		RETURN @intErrNo




GO

dba.stagetodbo
go
