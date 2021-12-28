SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_TerminateBenefits    Script Date: 8/15/2006 9:22:22 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_TerminateBenefits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_TerminateBenefits]
GO


   /***********************************************************************************  
MODIFICATION HISTORY  
  
    10/23/2003 kbeke terminate elections for benefits that are being termed,   
       or eligibility lost due to class change, etc  
  
***********************************************************************************/  
  
  
  
create procedure RollOver_TerminateBenefits (  
    @ProductsID int,   
    @OptionsID int,   
    @DiscontinuedDate smalldatetime  
)  
  
as   
  
    declare @status int, @return int, @CoverageID int  
      
  
  
    -----   
    declare pcTerm cursor for   
     select PersonsCoverageID   
     from PersonCoverage  
     where ProductsID = @ProductsID  
     and (@OptionsID = -1 or OptionsID = @OptionsID)  
     and (CoverageEndDate is null or CoverageEndDate >= @DiscontinuedDate)  
      
    open pcTerm  
    fetch next from pcTerm into @CoverageID  
    while @@fetch_status = 0  
     begin  
      
         update PersonCoverage  
         set CoverageEndDate = @DiscontinuedDate, CarrierTerminationDate = @DiscontinuedDate,   
          ProdOptCovTerminationDate = @DiscontinuedDate,   
          eeElectionTypeID = 6, eeEventID = 2, EventDate = @DiscontinuedDate,   
          ReasonID = null, ReasonText = null,   
          AuditLogonID = -5  
         where PersonsCoverageID = @CoverageID  
      
         fetch next from pcTerm into @CoverageID      
     end  
    close pcTerm  
    deallocate pcTerm  
      
      
    declare apcTerm cursor for   
     select AppPersonRecordID   
     from AppPersonCoverage  
     where ProductsID = @ProductsID  
     and (@OptionsID = -1 or OptionsID = @OptionsID)  
     and (CoverageEndDate is null or CoverageEndDate >= @DiscontinuedDate)  
      
    open apcTerm  
    fetch next from apcTerm into @CoverageID  
    while @@fetch_status = 0  
     begin  
      
         update AppPersonCoverage  
         set CoverageEndDate = @DiscontinuedDate, CarrierTerminationDate = @DiscontinuedDate,   
          ProdOptCovTerminationDate = @DiscontinuedDate,   
          eeElectionTypeID = 6, eeEventID = 2, EventDate = @DiscontinuedDate,   
          ReasonID = null, ReasonText = null,   
          AuditLogonID = -5  
         where AppPersonRecordID = @CoverageID  
      
         fetch next from apcTerm into @CoverageID      
     end  
    close apcTerm  
    deallocate apcTerm      
      
      
    declare ppcTerm cursor for   
     select PendingPersRecordID   
     from PendingPersCoverage  
     where ProductsID = @ProductsID  
     and (@OptionsID = -1 or OptionsID = @OptionsID)  
     and (CoverageEndDate is null or CoverageEndDate >= @DiscontinuedDate)  
      
    open ppcTerm  
    fetch next from ppcTerm into @CoverageID  
    while @@fetch_status = 0  
     begin  
      
         update PendingPersCoverage  
         set CoverageEndDate = @DiscontinuedDate, CarrierTerminationDate = @DiscontinuedDate,   
          ProdOptCovTerminationDate = @DiscontinuedDate,   
          eeElectionTypeID = 6, eeEventID = 2, EventDate = @DiscontinuedDate,   
          ReasonID = null, ReasonText = null,   
          AuditLogonID = -5  
         where PendingPersRecordID = @CoverageID  
      
         fetch next from ppcTerm into @CoverageID      
     end  
    close ppcTerm  
    deallocate ppcTerm        
      
      
    declare dcTerm cursor for   
     select DependentCoveragesID   
     from DependentCoverage dc inner join PersonCoverage pc on dc.PersonsCoverageID = pc.PersonsCoverageID  
     where pc.ProductsID = @ProductsID  
     and (@OptionsID = -1 or pc.OptionsID = @OptionsID)  
     and (dc.CoverageEndDate is null or dc.CoverageEndDate >= @DiscontinuedDate)  
      
    open dcTerm  
    fetch next from dcTerm into @CoverageID  
    while @@fetch_status = 0  
     begin  
      
         update DependentCoverage  
         set CoverageEndDate = @DiscontinuedDate,   
          eeElectionTypeID = 6, eeEventID = 2, EventDate = @DiscontinuedDate,   
          ReasonID = null, ReasonText = null,   
          AuditLogonID = -5  
         where DependentCoveragesID = @CoverageID  
      
         fetch next from dcTerm into @CoverageID      
     end  
    close dcTerm  
    deallocate dcTerm    
      
      
      
    declare adcTerm cursor for   
     select AppDepRecordID   
     from AppDependentCoverage dc inner join AppPersonCoverage pc on dc.PersonsCoverageID = pc.PersonsCoverageID  
     where pc.ProductsID = @ProductsID  
     and (@OptionsID = -1 or pc.OptionsID = @OptionsID)  
     and (dc.CoverageEndDate is null or dc.CoverageEndDate >= @DiscontinuedDate)  
      
    open adcTerm  
    fetch next from adcTerm into @CoverageID  
    while @@fetch_status = 0  
     begin  
      
         update AppDependentCoverage  
         set CoverageEndDate = @DiscontinuedDate,   
          eeElectionTypeID = 6, eeEventID = 2, EventDate = @DiscontinuedDate,   
          ReasonID = null, ReasonText = null,   
          AuditLogonID = -5  
         where AppDepRecordID = @CoverageID  
      
         fetch next from adcTerm into @CoverageID      
     end  
    close adcTerm  
    deallocate adcTerm   
      
      
      



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

