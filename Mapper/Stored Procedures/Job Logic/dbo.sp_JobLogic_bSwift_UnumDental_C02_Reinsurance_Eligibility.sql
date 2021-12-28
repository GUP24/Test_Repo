CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_UnumDental_C02_Reinsurance_Eligibility]
	(  
		@intClientID  		as int,   
		@intJobID    		as int,   
		@intSystemID   		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map BAFF EM data to the bSwift import spec 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			05/02/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_UnumDental_C02_Reinsurance_Eligibility'

SET	@varLogMsg	= 'Update DataIOGeneric for mapRecordType = EE'

UPDATE	DG
SET		Field14		=	CASE MC.[PlanID]
							WHEN '71790' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666640001P002C001'
												END
							WHEN '71791' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666640001P001C001'
												END
							WHEN '71911' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666660001P001C001'
													WHEN '002' THEN '008666660002P001C001'
												END
							WHEN '72192' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '007355910001P001C001'
												END
							WHEN '72193' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '007355910001P002C001'
												END
						END
FROM	DataIOGeneric DG
INNER JOIN DataIOMember ME	
	ON	ME.MemberID			= DG.KeyField1
	AND	ME.mapJobID			= DG.mapJobID
	AND	ME.mapDirectionFlag	= DG.mapDirectionFlag
	AND	ME.RelationCode		= '1'
INNER JOIN DataIOMemberCoverage MC	
	ON	ME.MemberID			= MC.MemberID
	AND	ME.mapJobID			= MC.mapJobID
	AND	ME.mapDirectionFlag	= MC.mapDirectionFlag
	AND	ME.RelationCode		= '1'
WHERE	ME.mapJobID			= @intJobID
	AND	ME.mapDirectionFlag	= 0 
	AND	MC.PlanID			IN ('71790','71791','71911','72192','72193')
	AND	MC.mapErrorCode		IS NULL
	AND	MC.PendingCoverageFlag	= 0
	AND	MC.TerminationDate	>= GetDate()
	AND	DG.mapRecordType	= 'EE'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET	@varLogMsg	= 'Update DataIOGeneric for mapRecordType = DP'

UPDATE	DG
SET		Field15		=	CASE DC.[PlanID]
							WHEN '71790' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666640001P002C001'
												END
							WHEN '71791' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666640001P001C001'
												END
							WHEN '71911' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '008666660001P001C001'
													WHEN '002' THEN '008666660002P001C001'
												END
							WHEN '72192' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '007355910001P001C001'
												END
							WHEN '72193' THEN	CASE ME.[DivisionCode]
													WHEN '001' THEN '007355910001P002C001'
												END
						END
FROM	DataIOGeneric DG
INNER JOIN DataIOMember ME	
	ON	ME.MemberID			= DG.KeyField1
	AND	ME.mapJobID			= DG.mapJobID
	AND	ME.mapDirectionFlag	= DG.mapDirectionFlag
	AND	ME.RelationCode		= '1'
INNER JOIN DataIOMemberCoverage MC	
	ON	ME.MemberID			= MC.MemberID
	AND	ME.mapJobID			= MC.mapJobID
	AND	ME.mapDirectionFlag	= MC.mapDirectionFlag
	AND	ME.RelationCode		= '1'
INNER JOIN DataIOMember DE
	ON	DE.SubscriberID		= ME.SubscriberID
	AND	DE.mapJobID			= ME.mapJobID
	AND	DE.mapDirectionFlag	= ME.mapDirectionFlag
	AND	DE.RelationCode		!= '1'
	AND	DE.MemberID			= DG.KeyField3
INNER JOIN DataIOMemberCoverage DC	
	ON	DE.MemberID			= DC.MemberID
	AND	MC.BenefitID		= DC.BenefitID
	AND	DE.mapJobID			= DC.mapJobID
	AND	DE.mapDirectionFlag	= DC.mapDirectionFlag
WHERE	DE.mapJobID			= @intJobID
	AND	DE.mapDirectionFlag	= 0 
	AND	DC.PlanID		IN ('71790','71791','71911','72192','72193')
	AND	DC.mapErrorCode		IS NULL
	AND	MC.mapErrorCode		IS NULL
	AND	DC.PendingCoverageFlag	= 0
	AND	MC.PendingCoverageFlag	= 0	
	AND	MC.TerminationDate	>= GetDate()
	AND	DG.mapRecordType	= 'DP'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	


RETURN



ERRORHANDLER:
--Get the SP Name
Select @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
