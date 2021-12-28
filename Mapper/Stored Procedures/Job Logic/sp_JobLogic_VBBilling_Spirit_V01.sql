 
  
CREATE PROCEDURE [dbo].[sp_JobLogic_VBBilling_Spirit_V01]      
(        
 @intClientID  as int,         
 @intJobID   as int,      
 @intSystemID  as int,      
 @intJobRunLogID  as int,      
 @intTestMode  as int,      
 @intAuditMode  as int,      
 @intTrackChanges as int      
)        
      
AS Begin      
      
/******************************************************************        
Purpose : This Proc will perform JobLogic for the Spirit Airlines      
   V01      
           
Inputs : mapClientID      
   mapJobID      
   mapSystemID      
   mapJobRunLogID      
   mapDirectionFlag      
      
Returns : None      
      
Authors : Dave Cammilleri March 1 2018      
      
   
      
Notes :      
      
DECLARE @intClientID    int         
DECLARE @intJobID      int      
DECLARE @intSystemID  int      
DECLARE @intJobRunLogID  int      
DECLARE @intTestMode    int      
DECLARE @intAuditMode    int      
DECLARE @intTrackChanges int      
      
SET @intClientID = 5001014      
SET @intJobID     = 3572      
SET @intSystemID = 3      
SET @intJobRunLogID = -1      
SET @intTestMode   = 1      
SET @intAuditMode   = 0      
SET @intTrackChanges= 0      
      
EXEC sp_JobLogic_VBBilling_Spirit_V01 @intClientID,       
             @intJobID,       
             @intSystemID,       
             @intJobRunLogID,       
             @intTestMode,       
             @intAuditMode,       
             @intTrackChanges      
*******************************************************************/        
        
Declare @intError   int      
Declare @varMessage   varchar(2000)      
Declare @varSPName   varchar(100)      
Declare @varLogMsg   varchar(255)      
Declare @vcRegValue   varchar(255)      
Declare @VBUseChangeView int      
      
SET @varSPName = 'sp_JobLogic_VBBilling_Spirit_V01'      
      
 Begin Try      
      
  /*************************************************************************      
  Get Use Change View Flag      
  *************************************************************************/      
  SET @varLogMsg = 'Get Use Change View Flag'      
      
  EXEC sp_mapGetDBRegValue @intClientID,      
        @intJobID,      
        'VBUseChangeView',      
        @VBUseChangeView OUTPUT      
      
  Set @VBUseChangeView = IsNull (@VBUseChangeView,1)      
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
  /******************************************************************      
  Create Temp Table      
  *******************************************************************/      
  Set @varLogMsg = 'Create Temp Table'      
      
  Select Distinct      
   D.KeyField1,      
   Sum (Case When DC.SourceProductID = 'GACC' And D.Field11 <> 'Delete' And DC.PolicyChangeCode Not In ('T','D','W') and Field13 not in ('A') Then DC.AnnualPremiumAmount / 12.0  Else '0.00' End) As BillPremiumAmount_GAC,      
   Sum (Case When DC.SourceProductID = 'GCI' And D.Field11 <> 'Delete' And DC.PolicyChangeCode Not In ('T','D','W') and Field14 not in ('A')  Then DC.AnnualPremiumAmount / 12.0   Else '0.00' End) As BillPremiumAmount_GCI,      
   Sum (Case When DC.SourceProductID = 'GHI' And D.Field11 <> 'Delete' And DC.PolicyChangeCode Not In ('T','D','W') and Field15 not in ('A')  Then DC.AnnualPremiumAmount / 12.0   Else '0.00' End) As BillPremiumAmount_GHI,    
    Sum (Case When DC.SourceProductID = 'WL' And D.Field11 <> 'Delete' And DC.PolicyChangeCode Not In ('T','D','W') and Field16 not in ('A')  Then DC.AnnualPremiumAmount / 12.0   Else '0.00' End) As BillPremiumAmount_WL,     
   Max (PF.BillFrequencyCode) As BillFrequencyCode,      
    Max(d.Field11) as field11      
  Into #TmpDIO      
  From DataIOGenericVBBilling D      
  Inner Join DataIOCaseCustomizationChange DC      
   On DC.mapJobId = D.mapJobId      
   And DC.TaxPayerId = D.KeyField1      
  Inner Join (Select      
      TaxPayerID,       
      BillFrequencyCode,      
      Row_Number () Over (Partition By TaxPayerID Order By Count (*) Desc) As PayRollFrequencyRank      
     From DataIOCaseCustomizationChange DC      
     Where mapJobID = @intJobID      
     Group By TaxPayerID, BillFrequencyCode) PF      
   On PF.TaxPayerID = D.KeyField1      
   And PF.PayRollFrequencyRank = 1      
  Where D.mapJobID = @intJobID      
   And D.mapErrorCode IS NULL      
   And D.mapDirectionFlag = 0      
   And @VBUseChangeView = 1      
  Group By D.KeyField1      
      
  Union All      
      
  Select Distinct      
   D.KeyField1,      
   Sum (Case When DC.SourceProductID = 'GACC' Then DC.AnnualPremiumAmount / 12.0  Else '0.00' End) As BillPremiumAmount_GAC,      
   Sum (Case When DC.SourceProductID = 'GCI' Then DC.AnnualPremiumAmount / 12.0  Else '0.00' End) As BillPremiumAmount_GCI,      
   Sum (Case When DC.SourceProductID = 'GHI' Then DC.AnnualPremiumAmount / 12.0  Else '0.00' End) As BillPremiumAmount_GHI,    
    Sum (Case When DC.SourceProductID = 'WL' Then DC.AnnualPremiumAmount / 12.0 Else '0.00' End) As BillPremiumAmount_WL,      
     
   Max (PF.BillFrequencyCode) As BillFrequencyCode,      
   Max(d.Field11) as field11      
  From DataIOGenericVBBilling D      
  Inner Join DataIOPolicyCurrent DC      
   On DC.mapJobId = D.mapJobId      
   And DC.TaxPayerId = D.KeyField1      
  Inner Join (Select      
      TaxPayerID,       
      BillFrequencyCode,      
      Row_Number () Over (Partition By TaxPayerID Order By Count (*) Desc) As PayRollFrequencyRank      
     From DataIOPolicyCurrent DC      
     Where mapJobID = @intJobID      
     Group By TaxPayerID, BillFrequencyCode) PF      
   On PF.TaxPayerID = D.KeyField1      
   And PF.PayRollFrequencyRank = 1      
  Where D.mapJobID = @intJobID      
   And D.mapErrorCode IS NULL      
   And D.mapDirectionFlag = 0      
   And @VBUseChangeView = 0      
  Group By D.KeyField1      
      
  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
        
  /*************************************************************************      
  Update Bill Premium Amounts      
  *************************************************************************/      
  Set @varLogMsg = 'Update Bill Premium Amounts'      
      
  Update D      
   Set D.Field4 = DC.BillFrequencyCode,      
    D.Field5 = DC.BillPremiumAmount_GAC,      
    D.Field6 = DC.BillPremiumAmount_GCI,      
    D.Field7 = DC.BillPremiumAmount_GHI,   
    D.Field8 = DC.BillPremiumAmount_WL       
--    D.Field8 = DC.BillPremiumAmount_GAC + DC.BillPremiumAmount_GCI + DC.BillPremiumAmount_GHI      
  From DataIOGenericVBBilling D      
  Inner Join #TmpDIO DC      
   On DC.KeyField1 = D.KeyField1      
  Where D.mapJobID = @intJobID      
   And D.mapErrorCode IS NULL      
   And D.mapDirectionFlag = 0      
      
  Update D        
   Set D.mapErrorCode = '99'        
          
  From DataIOGenericVBBilling D        
  Inner Join #TmpDIO DC        
   On DC.KeyField1 = D.KeyField1        
  Where D.mapJobID = @intJobID        
   And D.mapErrorCode IS NULL        
   And D.mapDirectionFlag = 0        
   and (DC.Field11 = 'Add' and      
  BillPremiumAmount_GAC = 0 and BillPremiumAmount_GCI = 0 and BillPremiumAmount_GHI = 0 )      
      
  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
 End Try      
      
 Begin Catch      
       
 --Get the SP name        
 SELECT @varSPName = object_name(@@procid)        
        
 -- Store the Error Message in the var        
 SELECT @varMessage =         
  CASE @intError        
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '        
  END        
        
 --This will Raise the Error with the SP Name :: Error Message Set Above        
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')        
 RAISERROR(@varMessage, 16, 1)        
        
 End Catch      
End      
    


go
dba.stagetodbo
go
