CREATE PROCEDURE STAGE.Stp_SetCurrentYearCoverageAsNextYearCoverage
(
	@iPersonsID int,    
	@iEmployersID int,
	@iAuditLogonID int,
	@iEventID int
)

AS
/**********************************************************************************************************************************************
	--ProcedureName	: Stp_SetCurrentYearCoverageAsNextYearCoverage
		-- Purpose		:  This is the parent procedure that calls a child procedure for CMB functionality
		-- Notes			: Spec 56-01
		-- Created By	: yogesh
		-- Created On	: 7/28/2004

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}
8/15/2005			yogesh			added extend Events check to the select. An Admin can extend the AE event and 
									the ee can use CMB to transfer the benefits,
									Check in EventTracker whether the AE event is open after it has been closed. This 
									indicates that the AE event was extended for the ee.
10/24/2007			Carlis			Removing transaction support

05/21/2008			Leland			Added query to set status = 2 for ineligible products not appearing in PersonProductEligibility
								Defect ID 7878

3/19/2009			Carlis			Added functionality for HSA product
**********************************************************************************************************************************************/

DECLARE @RetCode int--,@iEmployersID int
Declare @iProductsID int
Declare @blnProdElg int
Declare @dtToday  varchar(10)
Declare @vchrTransName varchar(50),@j int,@i int
Declare @tblCMB Table(ProductsID int,ProductName varchar(100),StatusFlag int,ProcessOrder int identity(1,1))

Set @dtToday = convert(varchar(10),getdate(),101)
Set @vchrTransName = ''

BEGIN
	SET NOCOUNT ON
	
	Insert into @tblCMB (ProductsID,ProductName,StatusFlag)
	Select DISTINCT nyp.ProductsID,nyp.ProductName,0
	from NextYearClassesOptions nyclo
			INNER JOIN NextYearProducts nyp ON nyclo.ProductsID = nyp.ProductsID
			INNER JOIN OESchedules oes ON oes.eeClassID = nyclo.eeClassID and oes.EmployersID = nyclo.EmployersID
			INNER JOIN OEScheduleProducts oesp ON oesp.OESchedulesID = oes.OESchedulesID and oesp.ProductsID = nyclo.ProductsID
			INNER JOIN Persons p ON p.eeClassID = oes.eeClassID and p.EmployersID = oes.EmployersID 
								and p.EmployersLocationID = oes.EmployersLocationID
			INNER JOIN OEDefaults oed ON oed.ProductsID = nyp.ProductsID
	Where oes.BeginDate <= @dtToday and 
	(oes.EndDate >= @dtToday OR (oes.EndDate < @dtToday and 
									Exists (Select * from EventTracker Where PersonsID = @iPersonsID and eeEventsID = 2
													and StatusFlag = 1)
								)
	) and p.PersonsID = @iPersonsID
	
	if @@Error != 0
		goto error_handler
		
	-- Insert HSA product if it is set up
	INSERT INTO @tblCMB (ProductsID,ProductName,StatusFlag)
	SELECT	p.ProductsID,p.ProductName,0
	FROM	NextYearDependencyProducts dp
			INNER JOIN NextYearProducts p ON dp.PrimaryProductID = p.ProductsID
			INNER JOIN @tblCMB cmb ON dp.DependencyProductID = cmb.ProductsID
	WHERE	eeProductTypeID = 14

	Select @i = count(*) from @tblCMB
	Set @j = 1
	
	if @i > 0
		BEGIN
			While @j <= @i
				BEGIN
					Set @blnProdElg = 0
					Set @RetCode = 0
					Select @iProductsID = ProductsID from @tblCMB Where ProcessOrder = @j
	
					Exec dbo.stp_ProductEligible @iPersonsID, @iEmployersID, @iProductsID, @iEventID, @dtToday , 1, @blnProdElg output 
					if @@Error != 0
						goto error_handler
					
					if @blnProdElg = 1
						BEGIN
			 				Exec  dbo.Stp_I_ContinueMyBenefitsByProduct 
			 						@iPersonsID, @iProductsID, @iAuditLogonID, @iEventID, 0,@vchrTransName,@RetCode Output
			 				
							if @@Error != 0
								goto error_handler
			 			END		
			 		Else if @blnProdElg = 0
			 			BEGIN
			 				-- if product is grandfathered and the ee has an opt out selection for the product do not present this product in 
			 				-- the benefit summary -- yogesh
			 				if exists (Select * from NextYearProducts Where ProductsID  = @iProductsID and GrandFatherProductFlag = 1)
			 					begin
			 						Set @RetCode =1
			 						Set @blnProdElg = 1
			 					end
			 			END

				 	If @RetCode  = 0 OR @blnProdElg = 0
						Update @tblCMB 
							Set StatusFlag = 1
						Where ProcessOrder = @j
					
					Set @j = @j + 1
				END
				update @tblCMB Set StatusFlag = 2 where ProductsID not in (select ProductsID from PersonProductEligibility where PersonProductEligibility.PersonsID = @iPersonsID and PersonProductEligibility.eeEventsID = @iEventID and RecordFlag = 1)
		END
	GOTO FlexProcessing
END
error_handler:
	Goto EndResult

FlexProcessing:	
	-- Flex Credit Processing Start outside of transaction as no context is handled here
	if exists (Select * from Employers e 
						INNER JOIN NextYearProducts p ON p.EmployersID = e.EmployersID 
			Where 	e.EmployersID = @iEmployersID and e.FlexCreditUsageFlag > 1 and 
					e.FlexUpdateFlag in (1,2,5,7) and (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1))
		Exec stp_RebalanceCredits 0,1,@iEmployersID,@iPersonsID
	-- Flex Credit Processing End

EndResult:
SELECT * FROM @tblCMB Where StatusFlag = 1


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
