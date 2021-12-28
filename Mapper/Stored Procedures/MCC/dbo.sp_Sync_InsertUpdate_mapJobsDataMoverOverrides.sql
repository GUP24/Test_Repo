CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsDataMoverOverrides
								(
	@mapJobsDataMoverOverrideID		int, 
	@mapJobsID			int, 
	@mapDataMoverOverrideGroupID int, 
	@Active				bit, 
	@GroupName			varchar(75), 
	@GroupDesc			varchar(255)
								)


AS


/******************************************************************
Purpose :	This Proc will update the mapJobsDataMoverOverrides table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	01/23/2009	

History:		

Notes:		

Sample:



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


INSERT INTO mapJobsDataMoverOverrides(
	[mapJobsDataMoverOverrideID], 
	[mapJobsID], 
	[mapDataMoverOverrideGroupID], 
	[Active]
	)
VALUES(
	@mapJobsDataMoverOverrideID		, 
	@mapJobsID			, 
	@mapDataMoverOverrideGroupID				,
	@Active		
	)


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
