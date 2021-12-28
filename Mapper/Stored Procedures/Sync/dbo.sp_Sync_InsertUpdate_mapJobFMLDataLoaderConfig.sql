CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobFMLDataLoaderConfig
					(
					  @mapJobID INT
					 ,@EmployerPartyID INT
					 ,@IncludeLeaveProtectionEligibility BIT
					 ,@IncludeLeavePeriod BIT
					 ,@IncludeLeavePeriodProtectionStatus BIT
					 ,@IncludeEmployee BIT
					 ,@ExcludeHistoricLeaves BIT
					 ,@IncludeActionHistory BIT
					 ,@KeepXNumberDaysHistory INT
					 ,@IncludeTreatmentDetails bit
							
							
							
					)


AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobFMLDataLoaderConfig table
			when MCC syncs data between environments
Returns :   None
Authors	:	Gaye Finn		09/01/2011
History	:	Gaye Finn 01/02/2012 - Add new field (qc#153200)
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

INSERT INTO mapJobFMLDataLoaderConfig 
		 (
		  mapJobID
         ,EmployerPartyID 
		 ,IncludeLeaveProtectionEligibility 
		 ,IncludeLeavePeriod 
		 ,IncludeLeavePeriodProtectionStatus 
		 ,IncludeEmployee 
		 ,ExcludeHistoricLeaves 
		 ,IncludeActionHistory 
		 ,KeepXNumberDaysHistory
		 ,IncludeTreatmentDetails
         )

VALUES (
		 @mapJobID 
		,@EmployerPartyID
		,@IncludeLeaveProtectionEligibility
		,@IncludeLeavePeriod
		,@IncludeLeavePeriodProtectionStatus 
		,@IncludeEmployee 
		,@ExcludeHistoricLeaves 
		,@IncludeActionHistory 
		,@KeepXNumberDaysHistory
		,@IncludeTreatmentDetails
)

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
