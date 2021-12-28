SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_DiscontinuedBenefits    Script Date: 8/15/2006 9:22:20 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_DiscontinuedBenefits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_DiscontinuedBenefits]
GO



/***********************************************************************************  
MODIFICATION HISTORY  
  
    10/23/2003 kbeke terminate elections for benefits that are being termed,   
       or eligibility lost due to class change, etc  
  
***********************************************************************************/  
  
  
  
create procedure RollOver_DiscontinuedBenefits (  
    @EmployersID int,   
    @DiscontinuedDate smalldatetime  
)  
  
as   
  
    declare @status int, @OptionsID int, @ProductsID int, @return int  
  
  
    ----- identify all products where being terminated  
    declare pTerm cursor for  
     select ProductsID   
     from Products  
     where EmployersID = @EmployersID  
     and ProductPlanEndDate = @DiscontinuedDate  
     and ProductTerminationAppFlag = 1 and ProductTerminationDate = ProductPlanEndDate  
     and GrandfatherProductFlag = 0  
       
    open pTerm  
    fetch next from pTerm into @ProductsID  
    while @@fetch_status = 0  
     begin  
      
         exec RollOver_TerminateBenefits @ProductsID, -1/*@OptionsID*/, @DiscontinuedDate  
      
      
         fetch next from pTerm into @ProductsID  
     end  
    close pTerm  
    deallocate pTerm  
      
      
      
    ----- identify all options where being terminated, where Product is not  
    declare oTerm cursor for  
     select o.ProductsID, o.OptionsID   
     from Products p inner join Options o on p.ProductsID = o.ProductsID  
     where p.EmployersID = @EmployersID  
     and p.ProductTerminationAppFlag = 0   
     and o.OptionTerminationAppFlag = 1 and o.OptionTerminationDate = @DiscontinuedDate  
     and o.GrandfatherOptionFlag = 0  
       
    open oTerm  
    fetch next from oTerm into @ProductsID, @OptionsID  
    while @@fetch_status = 0  
     begin  
      
         exec RollOver_TerminateBenefits @ProductsID, @OptionsID, @DiscontinuedDate  
      
      
         fetch next from oTerm into @ProductsID, @OptionsID  
     end  
    close oTerm  
    deallocate oTerm  
  


GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

