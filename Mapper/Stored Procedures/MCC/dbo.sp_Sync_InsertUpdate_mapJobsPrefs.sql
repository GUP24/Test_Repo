CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsPrefs
								(
								@mapJobsID									int,
								@mapConfigID 								int,
								@TestMode 									int,
								@NextYearMode 								int,
								@OutBoundChangesOnly 						int, 
								@AuditMode									int,
								@OutboundFilterPersons						varchar(1000),
								@OutboundFilterPersonCoverage				varchar(1000),
								@OutboundFilterDependents					varchar(1000),
								@OutboundFilterDependentCoverage 			varchar(1000),
								@OutboundFilterBeneficiaryCoveragePercents	varchar(1000)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/07/2004		Modified
														Always set @TestMode to 0

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF @TestMode = 1 SET @TestMode = 0

INSERT INTO [mapJobsPrefs]
	(
		[mapJobsID], 
		[mapConfigID], 
		[TestMode], 
		[NextYearMode], 
		[OutBoundChangesOnly], 
		[AuditMode], 
		[OutboundFilterPersons], 
		[OutboundFilterPersonCoverage], 
		[OutboundFilterDependents], 
		[OutboundFilterDependentCoverage], 
		[OutboundFilterBeneficiaryCoveragePercents]
	)
VALUES
	(
		@mapJobsID,
		@mapConfigID 								,
		@TestMode 									,
		@NextYearMode 								,
		@OutBoundChangesOnly 						, 
		@AuditMode									,
		@OutboundFilterPersons						,
		@OutboundFilterPersonCoverage				,
		@OutboundFilterDependents					,
		@OutboundFilterDependentCoverage 			,
		@OutboundFilterBeneficiaryCoveragePercents	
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
