CREATE PROCEDURE stage.sp_Sync_Select_mapJobFMLDataLoaderConfig
					(
					    @intEmployersID as int,   
						@intJobsID  as int  
					)


AS

/******************************************************************
Purpose :	This Proc will return data for the mapJobFMLDataLoaderConfig Table
Inputs  :   JobID		
Returns :   None
Authors	:	G Finn		09/01/2011
History	:	G FINN 02/02/2012 - Add new field (QC# 153200)
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT [mapJobID]
      ,[EmployerPartyID]
      ,[IncludeLeaveProtectionEligibility]
      ,[IncludeLeavePeriod]
      ,[IncludeLeavePeriodProtectionStatus]
      ,[IncludeEmployee]
      ,[ExcludeHistoricLeaves]
      ,[IncludeActionHistory]
      ,[KeepXNumberDaysHistory]
	  ,[IncludeTreatmentDetails]
 
 FROM [mapJobFMLDataLoaderConfig]
 WHERE	
	mapJobID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
