if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_Census_Load_Create_Logon]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Census_Load_Create_Logon]
GO


CREATE PROCEDURE [dbo].[sp_utl_Census_Load_Create_Logon]
		(	
			@intEmployersID		as int,
			@intJobsID 			as int,
			@intTriggerByPassOn as int = 0
		)

AS

/******************************************************************
Purpose :	This Proc will load create logon information for Census data 
			that was just inserted into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			01/24/2006

Note	:	Richard Collins		02/08/2007	
			Added code to re-enable triggers on failure to create Logons
			
			Richard Collins		11/05/2007
			Added code to use pwdencrypt(password) in creation of logons
			
			Richard Collins		04/01/2008
			Removed Password field (Clear Text)
			
			Richard Collins		07/31/2008
			Added lower case function to password prior to encryption
			
			Richard Collins
			Added Trigger By-pass capability

Sample:
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
DECLARE	@intEmployersID as 	int, 
		@intJobsID 		as 	int

SELECT	@intEmployersID = xx, 
		@intJobsID 		= xxx
*/


/******************************************************************
		Create Logon
*******************************************************************/
/******************************************************************
		Disable all trigger on Logon
*******************************************************************/
IF(@intTriggerByPassOn = 0)
BEGIN
ALTER TABLE Campus_Inc.dbo.Logon 
	DISABLE TRIGGER 
        ALL
END


        
        
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Logon Table
*******************************************************************/
DECLARE	@FieldID 		int,
		@Range 			int,
		@AuditLogonID 	int,
		@StartID 		int,
		@EndID 			int

DECLARE	@iMaxPersonID	int

SELECT	@FieldID 		= 16,		--	LogonID
		@Range 			= 1,
		@AuditLogonID 	= -99,
		@StartID 		= 0,
		@EndID 			= 0


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	Persons50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'I'
			)


IF @Range > 0
	BEGIN
		/******************************************************************
				Get the start and end id of a block of id in the range of all record
				in the Persons50 table
		*******************************************************************/
		EXEC dbo.stp_S_NewID	@FieldID 			= 	@FieldID,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END


		DECLARE @iMaxLogonID	int

		create table #tmp2
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[CampusPersonsID]	int,
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmp2'
		

		INSERT	INTO #tmp2
				(
					[CampusPersonsID]
				)

		SELECT	P.[CampusPersonsID]
		FROM	Persons50 AS P
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[CampusPersonsID] IS NOT NULL
		AND		P.[ChangeFlag] = 'I'
		ORDER BY
				[CampusPersonsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 5

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmp2'
		

		CREATE TABLE #Logon 
			(
				[CampusPersonsID]	int NOT NULL ,
				[LogonID] [int] NOT NULL ,
				[UserName] [varchar] (50) ,
				[Password] [varchar] (50) ,
				[PassLevel] [int] NOT NULL ,
				[DBConfigID] [int] NOT NULL ,
				[FirstLogon] [tinyint] NOT NULL ,
				[LogonType] [tinyint] NOT NULL ,
				[ePassword] [varbinary] (256) NULL ,
				[DataChangeDate] [smalldatetime] NULL ,
				[AuditLogonID] [int] NOT NULL ,
				[ClientID] [int] NULL ,
				[ClientUserKey] [varchar] (255) NULL 
			) 


		PRINT	'CREATE TABLE #Logon'
		

		SET	@iMaxLogonID = @StartID - 1
		/*
		select  @iMaxLogonID  = max(LogonID) + 1 
		from 	Campus_Inc.dbo.Logon
		*/


		PRINT	'select  @iMaxLogonID'
		

		INSERT	INTO #Logon
				(
				[CampusPersonsID],
				LogonID, 
				UserName, 
				Password, 
				PassLevel, 
				DBConfigId, 
				FirstLogon, 
				LogonType, 
				ePassword, 
				AuditLogonID
				)
		SELECT	
				P.[CampusPersonsID],
				t.[id_num] + @iMaxLogonID, 
				P.[InitialUserName],
				Lower(P.[InitialPassword]),
				3, 
				1, 
				1, 
				1, 
				NULL, 
				-99
		FROM	Persons50 AS P
				INNER JOIN #tmp2 AS t 	ON 	t.[CampusPersonsID]	=	P.[CampusPersonsID]
		WHERE	P.[mapJobsID] = @intJobsID
		ORDER BY
				P.[CampusPersonsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted #Logon'


		-- Insert record into the logon table in the inc database
		Insert 	into Campus_Inc.dbo.Logon 
				(
				LogonID, 
				UserName, 
				PassLevel, 
				DBConfigId, 
				FirstLogon, 
				LogonType, 
				ePassword, 
				DataChangeDate,
				AuditLogonID
				) 
		SELECT	
				t.LogonID, 
				t.UserName, 
				3, 
				1, 
				1, 
				1, 
				pwdencrypt(Lower(t.password)), 
				GETDATE(),
				-99
		FROM	#Logon AS t


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7

				GOTO ERRORHANDLER
			END


		PRINT	'Insert INTO Campus_Inc.dbo.Logon'


		/******************************************************************
				Disable all trigger on Persons
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Persons 
				DISABLE TRIGGER 
					ALL
		END
		


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8

				GOTO ERRORHANDLER
			END


		UPDATE	P
		SET		[LogonID] 	= 	L.[LogonID],
				[UserName]	=	L.[UserName]
		FROM	Persons AS P
				INNER JOIN #Logon AS L	ON	L.[CampusPersonsID]	=	P.[PersonsID]
		WHERE	P.[EmployersID] = @intEmployersID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9

				GOTO ERRORHANDLER
			END


		PRINT	'UPDATE Persons LogonID'


		/******************************************************************
				Enable all trigger on Persons
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Persons 
				ENABLE TRIGGER 
					ALL
		END
				



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10

				GOTO ERRORHANDLER
			END


		/******************************************************************
				Enable all trigger on Logon
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Campus_Inc.dbo.Logon 
				ENABLE TRIGGER 
					ALL
		END
						



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END


		DROP TABLE #tmp2


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 22

				GOTO ERRORHANDLER
			END


		DROP TABLE #Logon


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 13

				GOTO ERRORHANDLER
			END
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	/*
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID
	*/
	SET	@varSPName = 'sp_utl_Census_Load_Create_Logon'

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 2 	THEN 'Error! There was a Problem Disable all trigger on Logon.'
			WHEN 3 	THEN 'Error! There was a Problem executing stp_S_NewID.'
			WHEN 4 	THEN 'Error! There was a Problem create table #tmp2.'
			WHEN 5 	THEN 'Error! There was a Problem INSERT	INTO #tmp2.'
			WHEN 6 	THEN 'Error! There was a Problem CREATE TABLE #Logon.'
			WHEN 7 	THEN 'Error! There was a Problem Insert INTO Campus_Inc.dbo.Logon.'
			WHEN 8 	THEN 'Error! There was a Problem Disable all trigger on Persons.'
			WHEN 9 	THEN 'Error! There was a Problem UPDATE Persons LogonID.'
			WHEN 10 THEN 'Error! There was a Problem Enable all trigger on Persons.'
			WHEN 11 THEN 'Error! There was a Problem Enable all trigger on Logon.'
			WHEN 12 THEN 'Error! There was a Problem DROP TABLE #tmp2.'
			WHEN 13 THEN 'Error! There was a Problem DROP TABLE #Logon.'
			ELSE 'UNDEFINED ERROR!'
		END

	-- Failure to insert Logons		
	IF(@intError >= 8)
	BEGIN
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Campus_Inc.dbo.Logon 
				ENABLE TRIGGER 
				ALL
		END
	END

	-- Failure to UPDATE Persons LogonID.
	IF(@intError = 9)
	BEGIN
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Persons 
					ENABLE TRIGGER 
					ALL
					
			ALTER TABLE Campus_Inc.dbo.Logon 
				ENABLE TRIGGER 
				ALL
		END
	END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

