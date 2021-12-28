--if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MoveEmployersCustomizeMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_MoveEmployersCustomizeMessage]
--GO


/******************************************************************
Purpose :	This Proc will update the following table(s) for AE:
				EmployersCustomizeMessage

Authors	:	Bobby Viall			10/09/2007

Modification History:  
  
	04/02/2009		Bobby Viall		TD #8980	Added HSA ASP page translations for 137 to 136 & 139 to 138

*******************************************************************/

--	EXEC dba.StageToDBO


CREATE PROCEDURE Stage.RollOver_BulkMove_MoveEmployersCustomizeMessage (  
    @EmployersID int,   
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT
)  
  
AS
  
  
    DECLARE @return int,
    		@varSPName varchar(70),
			@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
    		@ProductsID int,
    		@eeAspPageID int,
    		@cy_eeAspPageID int,
    		@recordCount int,
    		@recordPosition int
  
	SET NOCOUNT ON

    SET @bError = 0
	SET @varErrorLogMsg = 'Insert EmployersCustomizeMessage into tempEmpMessage'
  
      
    CREATE TABLE #tempEmpMessage(recordPosition int identity(1,1),ProductsID int, eeAspPageID int)
	
	INSERT INTO #tempEmpMessage(ProductsID, eeAspPageID)
		SELECT	m.ProductsID, m.eeAspPageID  
		FROM	EmployersCustomizeMessage m
		INNER JOIN NextYearProducts p
			ON	m.ProductsID = p.ProductsID  
		WHERE	m.EmployersID			= @EmployersID  
			AND p.ProductPlanStartDate	= @PlanStartDate  
        	AND m.CurrentAEFlag			= 1
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempEmpMessage
	-- print	@recordCount
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@ProductsID = ProductsID,
					@eeAspPageID = eeAspPageID,
					@cy_eeAspPageID = (
						CASE eeAspPageID 
							WHEN 34 THEN 5  
							WHEN 35 THEN 33
							WHEN 37 THEN 6
							WHEN 38 THEN 36
							WHEN 43 THEN 12
							WHEN 44 THEN 42
							WHEN 46 THEN 13
							WHEN 47 THEN 45
							WHEN 53 THEN 23
							WHEN 54 THEN 52
							WHEN 56 THEN 22
							WHEN 57 THEN 55
							WHEN 59 THEN 24
							WHEN 60 THEN 58
							WHEN 62 THEN 25
							WHEN 63 THEN 61
							WHEN 65 THEN 26
							WHEN 66 THEN 64
							WHEN 71 THEN 41
							WHEN 72 THEN 70
							WHEN 75 THEN 73
							WHEN 76 THEN 74
							WHEN 82 THEN 81
							WHEN 84 THEN 83
							WHEN 92 THEN 89
							WHEN 93 THEN 91
							WHEN 95 THEN 90
							WHEN 96 THEN 94
							WHEN 103 THEN 102  
							WHEN 105 THEN 104  
							WHEN 107 THEN 106  
							WHEN 109 THEN 108  
							WHEN 137 THEN 136  
							WHEN 139 THEN 138   
						END)
			FROM	#tempEmpMessage
			WHERE	@recordPosition = recordPosition

				-- SELECT 'Gonna do ProductsID ' , @ProductsID, @eeAspPageID, @cy_eeAspPageID  

				IF (EXISTS (SELECT * FROM EmployersCustomizeMessage WHERE ProductsID = @ProductsID AND eeAspPageID = @cy_eeAspPageID) )  
					BEGIN  
						-- SELECT 'Updating - EmployersCustomizeMessage'
						SET @varErrorLogMsg = 'Update EmployersCustomizeMessage for ProductsID = ' + CAST(@ProductsID as varchar)
  
						UPDATE	ce  
						SET		eeAspSectionName	= ae.eeAspSectionName,   
								eeFeaturesID		= ae.eeFeaturesID,   
								ProductsID			= ae.ProductsID,  
								BenDepFlag			= ae.BenDepFlag,   
								CurrentAEFlag		= 0,   
								PersonsAdminFlag	= ae.PersonsAdminFlag,   
								Message				= ae.Message,   
								EmployerKey			= ae.EmployerKey,   
								AuditLogonID		= ae.AuditLogonID  
						FROM	EmployersCustomizeMessage ae 
						INNER JOIN EmployersCustomizeMessage ce 
							ON	ae.EmployersID		= ce.EmployersID   
							AND ae.ProductsID		= ce.ProductsID
							AND ae.PersonsAdminFlag	= ce.PersonsAdminFlag  
						WHERE	ae.ProductsID	= @ProductsID
							AND ae.eeAspPageID	= @eeAspPageID  
							AND ce.eeAspPageID	= @cy_eeAspPageID					

						IF @@ERROR != 0 
							BEGIN
								SET @bError = 1
								GOTO ERRORHANDLER
							END
					END  
				ELSE  
					BEGIN  
						-- SELECT 'Inserting - EmployersCustomizeMessage'
						SET @varErrorLogMsg = 'Insert into EmployersCustomizeMessage for ProductsID = ' + CAST(@ProductsID as varchar)
  
						INSERT INTO EmployersCustomizeMessage 
								(EmployersID, eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID,
								BenDepFlag, CurrentAEFlag, PersonsAdminFlag, Message, EmployerKey, AuditLogonID)  
						SELECT	EmployersID, @cy_eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID, 
								BenDepFlag, 0, PersonsAdminFlag, Message, EmployerKey, AuditLogonID  
						FROM	EmployersCustomizeMessage   
						WHERE	ProductsID	= @ProductsID 
							AND eeAspPageID	= @eeAspPageID 					

						IF @@ERROR != 0 
							BEGIN
								SET @bError = 1
								GOTO ERRORHANDLER
							END 
					END  

			SET	@recordPosition = @recordPosition + 1
		END
		
	DROP TABLE #tempEmpMessage
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

PRINT	'Step 6/6 Complete'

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