CREATE PROCEDURE stage.sp_Sync_Select_mapJobs
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Richard W Collins			5/17/2006	TD #1319 (BAEDI) and ITG #37427
			Added support for mapJobsTypeID to mapJobs Table

			Richard W Collins			02/06/2008	
			Added support for SSISServerAddressID to mapJobs Table
			
			
			Gaye Finn					11/09/2012
			Added support for mapInterfaceTypeID
										
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



SELECT 	[mapJobsID], 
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
FROM 	[mapJobs]
WHERE	mapJobsID = @intJobsID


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
