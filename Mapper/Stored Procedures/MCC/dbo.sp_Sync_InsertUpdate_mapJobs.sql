CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobs
								(
								@mapJobsID					int, 
								@mapEmployersID				int, 
								@JobName					varchar(50), 
								@Direction					varchar(3), 
								@FileLoaderServerID			int, 
								@FileLoaderArchiveServerID	int, 
								@SourceServerAddressID		int, 
								@DestServerAddressID		int, 
								@ActiveJob					int, 
								@mapBAFFStandardID			int,
								@mapJobsTypeID				int,
								@SSISServerAddressID		int,
								@mapInterfaceTypeID			int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/07/2004
										Change the Server Address ID to default to 99 for production server.
									
			Richard W Collins			05/16/2006	
										Modified to sync mapJobsTypeID
										
			Richard W Collins			02/06/2008
										Modified to sync SSISServerAddressID
										
			Gaye Finn					11/09/2012
										Modified to sync @mapInterfaceTypeID

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF (@SourceServerAddressID > 1) AND (@SourceServerAddressID < 99) SET @SourceServerAddressID = 99
IF (@DestServerAddressID > 1) AND (@DestServerAddressID < 99) SET @DestServerAddressID = 99

INSERT 	INTO [mapJobs]
		(
		[mapJobsID], 
		[mapEmployersID], 
		[JobName], 
		[Direction], 
		[FileLoaderServerID], 
		[FileLoaderArchiveServerID], 
		[SourceServerAddressID], 
		[DestServerAddressID], 
		[ActiveJob], 
		[mapBAFFStandardID],
		[mapJobsTypeID],
		[SSISServerAddressID],
		[mapInterfaceTypeID]
		)
VALUES
		(
		@mapJobsID,
		@mapEmployersID,
		@JobName,
		@Direction,
		@FileLoaderServerID,
		@FileLoaderArchiveServerID,
		@SourceServerAddressID,
		@DestServerAddressID,
		@ActiveJob,
		@mapBAFFStandardID,
		@mapJobsTypeID,
		@SSISServerAddressID,
		@mapInterfaceTypeID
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
