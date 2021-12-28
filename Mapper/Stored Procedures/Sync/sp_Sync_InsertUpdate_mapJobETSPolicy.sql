CREATE PROCEDURE [dbo].[sp_Sync_InsertUpdate_mapJobETSPolicy]
					(
						@mapJobID int,
						@PolicyNumber varchar(10),
						@ReportingPeriodFrequency int,	
						@ReportingPeriodLength int,	
						@ReportingPeriodEndOffSetFromRunDate INT,
						@ReportingPeriodEnd DATETIME,
						@ReportingPeriodStart DATETIME,
						@Active BIT
							
							
							
					)


AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobETSPolicy table
			when MCC syncs data between environments
Returns :   None
Authors	:	Gaye Finn		07/172011
History	:	
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

INSERT INTO mapJobETSPolicy 
			 ([mapJobID]
           ,[PolicyNumber]
           ,[ReportingPeriodFrequency]
           ,[ReportingPeriodLength]
           ,[ReportingPeriodEndOffSetFromRunDate]
           ,[ReportingPeriodEnd]
           ,[ReportingPeriodStart]
           ,[Active]
           
           )

VALUES (
		@mapJobID ,
		@PolicyNumber ,
		@ReportingPeriodFrequency,
		@ReportingPeriodLength,
		@ReportingPeriodEndOffSetFromRunDate,
		@ReportingPeriodEnd ,
		@ReportingPeriodStart ,
		@Active 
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
