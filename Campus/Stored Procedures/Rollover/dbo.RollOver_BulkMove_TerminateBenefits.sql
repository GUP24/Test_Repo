if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_TerminateBenefits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_TerminateBenefits]
GO


/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				PersonCoverage
				AppPersonCoverage
				PendingPersCoverage
				DependentCoverage
      			AppDependentCoverage

Authors	:	Bobby Viall			08/03/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_TerminateBenefits (
	@EmployersID int,  
    @ProductsID int,   
    @OptionsID int,   
    @DiscontinuedDate smalldatetime,
    @bError bit OUTPUT
)

AS


    DECLARE @return int,
    		@varSPName varchar(70),
			@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
    		@UpdateNumber money,
    		@AEDataChangeDate smalldatetime,
    		@CoverageID int,
    		@recordCount int,
    		@recordPosition int

    SET NOCOUNT ON

    SET @bError = 0
    
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update PersonCoverage'

    CREATE TABLE #tempPersonCoverage(recordPosition int identity(1,1),CoverageID int)
	
	INSERT INTO #tempPersonCoverage(CoverageID)
		SELECT PersonsCoverageID   
		FROM PersonCoverage  
		WHERE ProductsID = @ProductsID  
			AND (@OptionsID = -1 
				OR OptionsID = @OptionsID)  
			AND (CoverageEndDate IS NULL
				OR CoverageEndDate >= @DiscontinuedDate)
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempPersonCoverage
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@CoverageID = CoverageID 
			FROM	#tempPersonCoverage
			WHERE	recordPosition = @recordPosition
			
			UPDATE PersonCoverage  
			SET CoverageEndDate				= @DiscontinuedDate,
				CarrierTerminationDate		= @DiscontinuedDate,   
				ProdOptCovTerminationDate	= @DiscontinuedDate,   
				eeElectionTypeID			= 6, 
				eeEventID					= 2, 
				EventDate					= @DiscontinuedDate,   
				ReasonID					= NULL, 
				ReasonText					= NULL,
				DataChangeDate				= @AEDataChangeDate,   
				AuditLogonID				= -5  
			WHERE PersonsCoverageID = @CoverageID 
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END		
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempPersonCoverage

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PersonCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM PersonCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
    
    
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update AppPersonCoverage'

    CREATE TABLE #tempAppPersonCoverage(recordPosition int identity(1,1),CoverageID int)
	
	INSERT INTO #tempAppPersonCoverage(CoverageID)
		SELECT AppPersonRecordID   
		FROM AppPersonCoverage  
		WHERE ProductsID = @ProductsID  
			AND (@OptionsID = -1 
				OR OptionsID = @OptionsID)  
			AND (CoverageEndDate IS NULL 
				OR CoverageEndDate >= @DiscontinuedDate)
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempAppPersonCoverage
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@CoverageID = CoverageID 
			FROM	#tempAppPersonCoverage
			WHERE	recordPosition = @recordPosition
	
			UPDATE AppPersonCoverage  
			SET CoverageEndDate				= @DiscontinuedDate,
				CarrierTerminationDate		= @DiscontinuedDate,   
				ProdOptCovTerminationDate	= @DiscontinuedDate,   
				eeElectionTypeID			= 6, 
				eeEventID					= 2, 
				EventDate					= @DiscontinuedDate,   
				ReasonID					= NULL, 
				ReasonText					= NULL,   
				DataChangeDate				= @AEDataChangeDate,   
				AuditLogonID				= -5  
			WHERE AppPersonRecordID = @CoverageID 
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempAppPersonCoverage

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO AppPersonCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM AppPersonCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
      
      
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update PendingPersCoverage'

	CREATE TABLE #tempPendingPersCoverage(recordPosition int identity(1,1),CoverageID int)
	
	INSERT INTO #tempPendingPersCoverage(CoverageID)
		SELECT PendingPersRecordID   
		FROM PendingPersCoverage  
		WHERE ProductsID = @ProductsID  
			AND (@OptionsID = -1 
				OR OptionsID = @OptionsID)  
			AND (CoverageEndDate IS NULL
				OR CoverageEndDate >= @DiscontinuedDate)
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempPendingPersCoverage
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@CoverageID = CoverageID 
			FROM	#tempPendingPersCoverage
			WHERE	recordPosition = @recordPosition
			
			UPDATE PendingPersCoverage  
			SET CoverageEndDate				= @DiscontinuedDate, 
				CarrierTerminationDate		= @DiscontinuedDate,   
				ProdOptCovTerminationDate	= @DiscontinuedDate,   
				eeElectionTypeID			= 6, 
				eeEventID					= 2, 
				EventDate					= @DiscontinuedDate,   
				ReasonID					= NULL, 
				ReasonText					= NULL,   
				DataChangeDate				= @AEDataChangeDate,   
				AuditLogonID				= -5
			WHERE PendingPersRecordID = @CoverageID 
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempPendingPersCoverage

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PendingPersCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM PendingPersCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
      
      
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update DependentCoverage'

    CREATE TABLE #tempDependentCoverage(recordPosition int identity(1,1),CoverageID int)
	
	INSERT INTO #tempDependentCoverage(CoverageID)
		SELECT DependentCoveragesID   
		FROM DependentCoverage dc 
		INNER JOIN PersonCoverage pc 
			ON dc.PersonsCoverageID = pc.PersonsCoverageID  
		WHERE pc.ProductsID = @ProductsID  
			AND (@OptionsID = -1 
				OR pc.OptionsID = @OptionsID)  
			AND (dc.CoverageEndDate IS NULL
				OR dc.CoverageEndDate >= @DiscontinuedDate)
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempDependentCoverage
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@CoverageID = CoverageID 
			FROM	#tempDependentCoverage
			WHERE	recordPosition = @recordPosition
			      
			UPDATE DependentCoverage  
			SET CoverageEndDate		= @DiscontinuedDate,   
				eeElectionTypeID	= 6, 
				eeEventID			= 2, 
				EventDate			= @DiscontinuedDate,   
				ReasonID			= NULL, 
				ReasonText			= NULL,   
				DataChangeDate		= @AEDataChangeDate,  
				AuditLogonID		= -5
			WHERE DependentCoveragesID = @CoverageID 
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempDependentCoverage

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DependentCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM DependentCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
      
      
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update AppDependentCoverage'

    CREATE TABLE #tempAppDependentCoverage(recordPosition int identity(1,1),CoverageID int)
	
	INSERT INTO #tempAppDependentCoverage(CoverageID)
		SELECT AppDepRecordID   
		FROM AppDependentCoverage dc 
		INNER JOIN AppPersonCoverage pc 
			ON dc.PersonsCoverageID = pc.PersonsCoverageID  
		WHERE pc.ProductsID = @ProductsID  
			AND (@OptionsID = -1 
				OR pc.OptionsID = @OptionsID)  
			AND (dc.CoverageEndDate IS NULL
				OR dc.CoverageEndDate >= @DiscontinuedDate)
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempAppDependentCoverage
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@CoverageID = CoverageID 
			FROM	#tempAppDependentCoverage
			WHERE	recordPosition = @recordPosition
			
			UPDATE AppDependentCoverage  
			SET CoverageEndDate		= @DiscontinuedDate,   
				eeElectionTypeID	= 6, 
				eeEventID			= 2, 
				EventDate			= @DiscontinuedDate,   
				ReasonID			= NULL, 
				ReasonText			= NULL,   
				DataChangeDate		= @AEDataChangeDate,   
				AuditLogonID		= -5
			WHERE AppDepRecordID = @CoverageID 
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempAppDependentCoverage

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO AppDependentCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM AppDependentCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

RETURN (@bError)


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = @varErrorLogMsg
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')
	PRINT (@varMessage)

	RETURN (@bError)
	
	
GO
