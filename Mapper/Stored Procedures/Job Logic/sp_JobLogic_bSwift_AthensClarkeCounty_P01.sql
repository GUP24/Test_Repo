CREATE PROCEDURE [dbo].[sp_JobLogic_bSwift_AthensClarkeCounty_P01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)
As

Begin

/******************************************************************
Purpose :


Returns : None

Authors : Gaye Finn 2013-05-17

History : Bobby Viall 2013-07-18
Updated logic per latest ISD

Patrick Killalea 10/Feb/2014
Modification to Nontob logic to fix Production data issue QC#189278

Sean Macklin 07-Aug-2015
Modification to Nontob logic to fix Production data issue QC#189278

Notes :

*******************************************************************/

	DECLARE @intError int
	DECLARE @varMessage varchar(255)
	DECLARE @varSPName varchar(50)
	DECLARE @varStoredProc varchar(200)
	DECLARE @varLogMsg varchar(500)
	DECLARE @vcRegValue VARCHAR(255)

	BEGIN TRY
		SET @varSPName = 'sp_JobLogic_bSwift_AthensClarkeCounty_P01'

		/******************************************************************
		Update the Emp Subject for 'NonTab' Plans
		*******************************************************************/

		DECLARE @bAE BIT = 0

		EXEC sp_mapGetDBRegValue @intClientID,
								 @intJobID,
								 'AE',
								 @vcRegValue OUTPUT

		IF ISNULL(@vcRegValue,0) = 1
		BEGIN
			SET @bAE = 1
		END

		SET @varLogMsg = 'Update the Emp Subject for NonTob Plans based on Tobacco Use'

		UPDATE D
			SET Field4 = 'N'
		FROM DataIOGenericBSWIFT D
		INNER JOIN (SELECT DISTINCT ME.KeyField1
					FROM DataIOGenericBSWIFT ME
					INNER JOIN DataIOMemberAdditionalInfo MA
						ON ME.mapJobID = MA.mapJobID
						AND ME.KeyField2 = MA.MemberID
						AND MA.TobaccoUserFlag = 1
					INNER JOIN DataIOClientBenefitPlan BP
						ON ME.mapJobID = BP.mapJobID
						AND ME.Field150 = BP.PlanID
						AND BP.BenefitPlanTypeID In (1,99)
					WHERE me.mapJobID = @intJobID) D2
			ON D.KeyField1 = D2.KeyField1
		WHERE	mapJobID = @intJobID
			AND mapRecordType = 'E'
			AND mapErrorCode IS NULL
			AND Field3 = 'nontob'

		EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg

		SET @varLogMsg = 'Exclude plan 93375 where there is a pending coverage'

		UPDATE DI
			SET DI.mapErrorCode = '100'
		FROM DataIOGenericBSWIFT DI
		INNER JOIN DataIOMemberCoverage MC
			ON	MC.MemberId = DI.KeyField2
			AND MC.PlanId = '93375'
			AND MC.mapErrorCode IS NULL
			AND MC.PendingCoverageFlag <> 0
			AND MC.mapJobId = @intJobID
		WHERE	DI.mapJobID = @intJobID
			AND DI.Field2 = 'vltd'

		EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg

	END TRY

	BEGIN CATCH

		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RAISERROR(@varMessage, 16, 1)

	END CATCH;
End

go
dba.stagetodbo
go
