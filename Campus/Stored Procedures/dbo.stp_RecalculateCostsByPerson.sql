
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_RecalculateCostsByPerson]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_RecalculateCostsByPerson]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		RecalculateCostsByPerson
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]
for a given person, will recalculate all costs 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
03/08/2004	yogesh			added filter for not to process records 
07/19/2004	yogesh			products that have "Frozen Costs" set to yes should not be processed for cost recalc
							Eliminated the use of two cursors
********************************************************************************/
CREATE PROCEDURE dbo.stp_RecalculateCostsByPerson
		@PersonsID integer,
		@AuditLogonID int,
		@EventID int
AS
	SET NOCOUNT ON
Declare @iProductsID int, @iEmployersID int,@iProcessFlag int
Declare @j int,@i int
Declare @tblmanualRecalc Table (ProductsID int,ProcessFlag int,ProcessOrder int identity(1,1))

-- Calculate Cost for all Current coverage, Pending coverage Due to EOI and Pending coverage due to QLE and Future date.
Select @iEmployersID = EmployersID from Persons Where PersonsiD = @PersonsID

Insert into @tblmanualRecalc (ProductsID,ProcessFlag)
	Select ProductsID,0 
	from Products where EmployersID = @iEmployersID and eeProductTypeID not in (7, 9,12,13) and FrozenCostFlag = 0
Insert into @tblmanualRecalc (ProductsID,ProcessFlag)
	select ProductsID,1  from NextYearProducts where EmployersID = @iEmployersID and eeProductTypeID not in (7, 9,12,13) and FrozenCostFlag = 0

Select @i = count(*) from @tblManualRecalc
Set @j = 1

If @i > 0
	BEGIN
		while @j < = @i
			begin
				Select @iProductsID = productsID,@iProcessFlag = ProcessFlag 
				from @tblmanualRecalc 
				Where ProcessOrder = @j
						
				if @iProcessFlag = 0
					exec Stp_SaveReCalculatedCost @PersonsID, @iEmployersID, @iProductsID, @AuditLogonID, @EventID
				Else
					exec Stp_SaveReCalculatedCost_ForNextYear @PersonsID, @iEmployersID, @iProductsID, @AuditLogonID, @EventID
		
				if @@error != 0
					goto EndResult
					
				Set @j = @j + 1
			end
		-- After Completion of this proces any scheduled Auto Recalc should be disabled 
		Update CostProcessing 
			Set	StatusFlag = 1,
				ProcessDateTime = getdate(),
				AuditLogonID = AuditLogonID
		Where PersonsID = @PersonsID and StatusFlag = 0 			
	END

EndResult:
	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



