--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MoveEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_MoveEmployer]
--GO


/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				EmployerSalaryLabel
				EmployersZipCodes
				PayCycle
				PayCalendar

Authors	:	Bobby Viall			07/31/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178
	03/27/2009		Bobby Viall		TD #8980	Added Update & Insert logic for new tables, EmployersQuestion & NextYearEmployersQuestion

*******************************************************************/

-- EXEC dba.StageToDBO


CREATE PROCEDURE STAGE.RollOver_BulkMove_MoveEmployer (  
    @EmployersID int, 
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT 
)  
  
AS   
  
    DECLARE	@return int,
    		@varSPName varchar(70),
    		@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
    		@UpdateNumber money,
    		@AEDataChangeDate smalldatetime,   
        	@PayCycleID int, 
        	@PayKey int, 
        	@CYPID int,
    		@recordCount int,
    		@recordPosition int

    SET NOCOUNT ON

    SET @bError = 0
    --PRINT	'- Move Employer -'
  	SET @AEDataChangeDate = GetDate()
	  
    /** Employers **/  
    SET @varErrorLogMsg = 'Update NextYearSalLabels to EmployerSalaryLabel'

    UPDATE	e  
    SET	Salary1Label = IsNull(nys.Salary1Label, e.Salary1Label) ,  
        Salary2Label = IsNull(nys.Salary2Label, e.Salary2Label) ,  
        Salary3Label = IsNull(nys.Salary3Label, e.Salary3Label) ,   
        Salary4Label = IsNull(nys.Salary4Label, e.Salary4Label) ,   
        Salary5Label = IsNull(nys.Salary5Label, e.Salary5Label) ,   
        Salary6Label = IsNull(nys.Salary6Label, e.Salary6Label) ,   
        Salary7Label = IsNull(nys.Salary7Label, e.Salary7Label) ,
        DataChangeDate = @AEDataChangeDate
        --AuditLogonID = -177  
    FROM	EmployerSalaryLabel e 
    LEFT OUTER JOIN NextYearSalLabels nys 
    	ON	nys.EmployersID = e.EmployersID  
    WHERE	e.EmployersID = @EmployersID
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployerSalaryLabelHistory 
		SELECT	*,@UpdateNumber, GetDate() 
		FROM	EmployerSalaryLabel
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	  
  
     
    /*** NextYearEmployersZipCodes ***/  
/*  
    delete cy   
    from EmployersZipCodesOptions cy left outer join NextYearEmployersZipCodes ny on cy.EmployersID = ny.EmployersID and cy.EmployersZipCodes = ny.EmployersZipCodes  
    where ny.EmployersZipCodes is null and cy.EmployersID = @EmployersID  
  
    delete cy  
    from EmployersZipCodes cy left outer join NextYearEmployersZipCodes ny on cy.EmployersID = ny.EmployersID and cy.EmployersZipCodes = ny.EmployersZipCodes  
    where ny.EmployersZipCodes is null and cy.EmployersID = @EmployersID  
*/  
    SET @varErrorLogMsg = 'Insert NextYearEmployersZipCodes to EmployersZipCodes'

    INSERT INTO EmployersZipCodes 
    		(EmployersID, EmployersZipCodes, EmployerKey, DataChangeDate, AuditLogonID)  
    SELECT	ny.EmployersID, ny.EmployersZipCodes, ny.EmployerKey, @AEDataChangeDate, ny.AuditLogonID  
    FROM	NextYearEmployersZipCodes ny 
    LEFT OUTER JOIN EmployersZipCodes cy 
    	ON	ny.EmployersID = cy.EmployersID 
    	AND ny.EmployersZipCodes = cy.EmployersZipCodes  
    WHERE	ny.EmployersID = @EmployersID
    	AND cy.EmployersZipCodes IS NULL
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersZipCodesHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM EmployersZipCodes
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	 
		
  
    /*** NextYearPayCycle ***/
	CREATE TABLE #tempNextYearPayCycle(recordPosition int identity(1,1), PayCycleID int, PayKey varchar(30))
	
	INSERT INTO #tempNextYearPayCycle(PayCycleID, PayKey)
		SELECT DISTINCT PayCycleID, EmployerKey 
		FROM	NextYearPayCycle 
		WHERE	EmployersID = @EmployersID 
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempNextYearPayCycle
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@PayCycleID = PayCycleID,
					@PayKey		= PayKey
			FROM	#tempNextYearPayCycle
			WHERE	recordPosition = @recordPosition
			  
			IF EXISTS (
				SELECT * 
				FROM PayCycle 
				WHERE EmployersID = @EmployersID 
					AND EmployerKey = @PayKey)
	
				BEGIN  
					SELECT @CYPID = PayCycleID 
					FROM PayCycle 
					WHERE EmployersID = @EmployersID 
						AND EmployerKey = @PayKey  
	
					/*** PayCycle ***/
					SET @varErrorLogMsg = 'Update NextYearPayCycle to PayCycle'
	
					UPDATE pc  
					SET PayCycleName	= ny.PayCycleName,   
						NbOfPayChecks	= ny.NbOfPayChecks,   
						EmployerKey		= ny.EmployerKey,   
						DataChangeDate	= @AEDataChangeDate   
						--AuditLogonID	= -177  
					FROM	PayCycle pc 
					INNER JOIN NextYearPayCycle ny 
						ON	pc.EmployersID	= ny.EmployersID 
						AND pc.EmployerKey	= ny.EmployerKey  
					WHERE	pc.EmployersID	= @EmployersID 
						AND ny.PayCycleID	= @PayCycleID
	
					IF @@ERROR != 0 
						BEGIN  
							SET @bError = 1
							GOTO ERRORHANDLER
						END	
	
					/** PayCalendar **/    
					SET @varErrorLogMsg = 'Delete from PayCalendar'
	
					DELETE 
					FROM PayCalendar
					WHERE PayCycleID = @CYPID
	
					IF @@ERROR != 0 
						BEGIN  
							SET @bError = 1
							GOTO ERRORHANDLER
						END
	
	
					/*** PayCalendar ***/  
					SET @varErrorLogMsg = 'Insert NextYearPayCalendar to PayCalendar'
	
					INSERT INTO PayCalendar 
						(PayCalendarID, PayCycleID, EmployersID, PayrollSnapDate, PayrollFeedDate, 
						PayYearDate, EmployerKey, DataChangeDate, AuditLogonID)  
					SELECT	PayCalendarID, @CYPID, EmployersID, PayrollSnapDate, PayrollFeedDate, 
							PayYearDate, EmployerKey, @AEDataChangeDate, AuditLogonID  
					FROM	NextYearPayCalendar  
					WHERE	EmployersID = @EmployersID 
						AND PayCycleID = @PayCycleID 
	
					IF @@ERROR != 0 
						BEGIN  
							SET @bError = 1
							GOTO ERRORHANDLER
						END
	
				END  
			ELSE  
				BEGIN  
					/*** PayCycle ***/
					SET @varErrorLogMsg = 'Insert NextYearPayCycle to PayCycle'
	
					INSERT INTO PayCycle 
						(PayCycleID, EmployersID, PayCycleName, NbOfPayChecks, EmployerKey, DataChangeDate, AuditLogonID)  
					SELECT	ny.PayCycleID, ny.EmployersID, ny.PayCycleName, ny.NbOfPayChecks, ny.EmployerKey, @AEDataChangeDate, ny.AuditLogonID  
					FROM	NextYearPayCycle ny
					LEFT OUTER JOIN PayCycle cy
						ON	ny.PayCycleID	= cy.PayCycleID
					WHERE	ny.EmployersID	= @EmployersID 
						AND ny.PayCycleID	= @PayCycleID
						AND cy.PayCycleID	IS NULL
	
					IF @@ERROR != 0 
						BEGIN  
							SET @bError = 1
							GOTO ERRORHANDLER
						END
	
					/*** PayCalendar ***/  
					SET @varErrorLogMsg = 'Insert NextYearPayCalendar to PayCalendar'
	
					INSERT INTO PayCalendar 
						(PayCalendarID, PayCycleID, EmployersID, PayrollSnapDate, PayrollFeedDate, 
						PayYearDate, EmployerKey, DataChangeDate, AuditLogonID)  
					SELECT	ny.PayCalendarID, ny.PayCycleID, ny.EmployersID, ny.PayrollSnapDate, ny.PayrollFeedDate, 
							ny.PayYearDate, ny.EmployerKey, @AEDataChangeDate, ny.AuditLogonID  
					FROM	NextYearPayCalendar ny
					LEFT OUTER JOIN PayCalendar cy
						ON	ny.PayCalendarID	= cy.PayCalendarID 
					WHERE	ny.EmployersID		= @EmployersID 
						AND ny.PayCycleID		= @PayCycleID
						AND cy.PayCalendarID	IS NULL
	
					IF @@ERROR != 0 
						BEGIN  
							SET @bError = 1
							GOTO ERRORHANDLER
						END
				END
									
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempNextYearPayCycle			
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PayCycleHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	PayCycle
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	IN (-177,-178)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PayCalendarHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	PayCalendar
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	IN (-177,-178)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	  
  
     
    /*** NextYearEmployersQuestion ***/
	SET @varErrorLogMsg = 'Update EmployersQuestion with NextYearEmployersQuestion'

    UPDATE	CYEQ 
	SET		eeQuestionID			= NYEQ.eeQuestionID,
			EmployersID				= NYEQ.EmployersID,
			ProductsID				= NYEQ.ProductsID,
			QuestionText			= NYEQ.QuestionText,
			ConfirmationPageFlag	= NYEQ.ConfirmationPageFlag,
			DataChangeDate			= @AEDataChangeDate,
			AuditLogonID			= NYEQ.AuditLogonID
	FROM	EmployersQuestion CYEQ
	INNER JOIN NextYearEmployersQuestion NYEQ
		ON	NYEQ.eeQuestionID		= CYEQ.eeQuestionID
		AND	NYEQ.EmployersID		= CYEQ.EmployersID
		AND	NYEQ.ProductsID			= CYEQ.ProductsID
	INNER JOIN NextYearProducts NYP
		ON	NYEQ.ProductsID				= NYP.ProductsID
		AND NYEQ.EmployersID			= NYP.EmployersID
		AND NYEQ.EmployersID			= @EmployersID
		AND NYP.ProductPlanStartDate	= @PlanStartDate
			
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END			
	
	
	SET @varErrorLogMsg = 'Insert NextYearEmployersQuestion into EmployersQuestion'
	
	INSERT INTO EmployersQuestion 
		(eeQuestionID, EmployersID, ProductsID, QuestionText, ConfirmationPageFlag, DataChangeDate, AuditLogonID)
	SELECT	NYEQ.eeQuestionID, NYEQ.EmployersID, NYEQ.ProductsID, NYEQ.QuestionText, 
			NYEQ.ConfirmationPageFlag, @AEDataChangeDate, NYEQ.AuditLogonID
	FROM	NextYearEmployersQuestion NYEQ
	LEFT JOIN EmployersQuestion CYEQ
		ON	NYEQ.eeQuestionID			= CYEQ.eeQuestionID
		AND	NYEQ.EmployersID			= CYEQ.EmployersID
		AND	NYEQ.ProductsID				= CYEQ.ProductsID
	INNER JOIN NextYearProducts NYP
		ON	NYEQ.EmployersID			= NYP.EmployersID
		AND NYEQ.ProductsID				= NYP.ProductsID
	WHERE	NYEQ.EmployersID			= @EmployersID
		AND NYP.ProductPlanStartDate	= @PlanStartDate
		AND CYEQ.eeQuestionID			IS NULL
			
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
		
		
	/*** Update EmployersQuestion History ***/	
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT
	
	INSERT INTO EmployersQuestionHistory 
		SELECT	*,@UpdateNumber, GetDate() 
		FROM	EmployersQuestion
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate


	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		


	

PRINT	'Step 3/6 Complete'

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