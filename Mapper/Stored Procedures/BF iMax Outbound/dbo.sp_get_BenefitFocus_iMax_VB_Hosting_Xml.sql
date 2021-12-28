create PROCEDURE stage.sp_get_BenefitFocus_iMax_VB_Hosting_Xml ( @intJobID int ) AS                                         
                                      
--EXEC DBA.STAGETODBO                                       
                                      
/*************************************************************************                                        
                                      
Purpose : Returns XML data in the iMax format for VB Hosting                                        
Inputs :                                        
Returns :                                        
Created : P Killalea 05/13/2015                                        
History :                                        
                                      
**************************************************************************                                        
EXEC sp_get_BenefitFocus_iMax_VB_Hosting_Xml 3953 --3128                                        
*************************************************************************/                                         
                                      
DECLARE @varMessage varchar(255)                                       
DECLARE @varSPName varchar(50)                                       
DECLARE @intSenderID int = 1                                       
DECLARE @x xml                                         
                                    
BEGIN TRY                                       
  SET @x =                             
(--iMax                            
 SELECT                            
  (--FileMetaData                             
   SELECT                             
    FileVersion AS 'eoi.FileVersion',                            
    REPLACE(CONVERT(VARCHAR(8),GETDATE(),5),'-','') + REPLACE(CONVERT(VARCHAR(6),GETDATE(),8),':','') AS 'eoi.FileID',                          
    SponsorCount AS 'eoi.SponsorCount',                            
    ContractCount AS 'eoi.ContractCount',                            
    SenderID AS 'eoi.SenderID',                            
    ReceiverID AS 'eoi.ReceiverID',       
    SponsorCarrierID AS 'eoi.SponsorCarrierId',                          
    UsageInd AS 'eoi.UsageInd'                                
   FROM DataIOiMaxFileMetaData                            
   WHERE mapJobID = @intJobID AND mapDirectionFlag = '0'                          
   FOR XML PATH('eoi.FileMetaData'), TYPE                            
  ),                            
  (--Sender                            
   SELECT                            
    InsurerName AS 'eoi.InsurerName',                            
    (--Sponsors                            
     SELECT                                   
      (--Sponsor                            
       SELECT                             
        Sponsor.Name AS 'eoi.Name',                            
        Sponsor.GroupIdentifier AS 'eoi.GroupIdentifier',                            
        (--Contracts                            
         SELECT                             
          (--Contract                            
           SELECT                                         
            SubscriberID AS 'eoi.SubscriberID',                            
            (--Member                            
             SELECT                          
              FirstName AS 'eoi.FirstName',                        
              MiddleName AS 'eoi.MiddleName',                           
              LastName AS 'eoi.LastName',                                                         
              SSN AS 'eoi.SSN',                            
              'S' AS 'eoi.PersonType',                        
              BirthDate AS 'eoi.BirthDate',                                         
              (--Benefits                            
               SELECT                            
           (--Benefit                            
                 SELECT                            
                  BenefitType AS [@BenefitType],                                               
                  ProductID AS 'eoi.ProductID',             
                  CoverageLevel AS 'eoi.ApprovalInd',                            
                  CoverageAmount AS 'eoi.CoverageAmount',                            
                  CoverageEffectiveDate AS 'eoi.CoverageEffectiveDate',                   
                  CoverageEndDate AS 'eoi.AdjustedEffectiveDate'                        
                 FROM DataIOiMaxBenefit Benefit                            
                 WHERE mapJobID = @intJobID                            
                  AND MemberId = Member.MemberId                            
                  AND mapErrorCode IS NULL                      
                 ORDER BY mapActionCode ASC                          
                 FOR XML PATH('eoi.Benefit'), TYPE                            
                )                            
               FOR XML PATH('eoi.Benefits'), TYPE                            
              )                        
             FROM DataIOiMaxMember Member                            
             WHERE Member.mapJobID = @intJobID                            
              AND Member.ContractId = Contract.ContractId                            
              AND mapErrorCode IS NULL                            
             FOR XML PATH('eoi.Member'), TYPE                            
            )                            
           FROM DataIOiMaxContract Contract                            
           WHERE Contract.mapJobID = @intJobID                            
            AND Contract.mapRecordType = Sponsor.mapRecordType                            
            AND mapErrorCode IS NULL                            
           FOR XML PATH('eoi.Contract'), TYPE                            
          )                            
         FOR XML PATH('eoi.Contracts'), TYPE                            
        )                            
       FROM DataIOiMaxSponsor Sponsor                            
     WHERE Sponsor.mapJobID = @intJobID                            
        AND Sponsor.SenderId = Sender.SenderId                            
        AND mapErrorCode IS NULL                            
       FOR XML PATH('eoi.Sponsor'), TYPE                            
      )                            
     FOR XML PATH('eoi.Sponsors'), TYPE                            
    )                            
   FROM DataIOiMaxSender Sender                            
   WHERE Sender.mapJobID = @intJobID                            
    AND mapErrorCode IS NULL                            
   FOR XML PATH('eoi.Sender'), TYPE                            
  )                            
 FOR XML PATH('eoi.eoiMaxwebsite')                            
)                                      
                
select @x                
                  
END TRY                                         
BEGIN CATCH --Get the SP Name from theSysObjects Table                                        
SELECT @varSPName = OBJECT_NAME(@@PROCID) -- Store the Error Message in the var                                        
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() AS varchar) + ';Error Message is: '                                       
+ ERROR_MESSAGE() + ';Error At Line:  ' + Cast(ERROR_LINE() AS varchar) --This will Raise the Error with the SP Name :: Error Message Set Above                                        
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                      
RAISERROR(@varMessage, 16, 1)                                       
END CATCH; 

go
dba.stagetodbo
go
