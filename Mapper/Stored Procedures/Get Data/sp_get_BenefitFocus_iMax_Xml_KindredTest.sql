CREATE PROCEDURE [STAGE].[sp_get_BenefitFocus_iMax_Xml_KindredTest]    
(    
 @intJobID int    
)     
AS    
    
/*************************************************************************    
Purpose : Returns XML data in the iMax format    
Inputs :     
Returns :     
Created : 10/06/2013    
History :     
    
**************************************************************************    
EXEC sp_get_BenefitFocus_iMax_Xml 3128    
*************************************************************************/    
DECLARE @varMessage varchar(255)    
DECLARE @varSPName varchar(50)    
DECLARE @intSenderID int = 1    
DECLARE @x xml    
    
BEGIN TRY    
  
update dio   
set maperrorcode = '35324'  
from DataIOiMaxContract dio  
where mapJobID = @intJobID  
and SponsorId in (36324)  
and SubscriberID in (select SSN from DataIOiMaxKindredSSNToRemove3128)  
  
  
select COUNT(*) as DupCount,ContractId,MemberId into #tmpDupMem  
from DataIOiMaxMember  
where mapJobID = @intJobID  
group by ContractId,MemberId  
having COUNT(*) > 1  
  
  
select max(mapRecordID) as mapRecordID,m.ContractId, m.MemberId into #tmpDupRecID  
from DataIOiMaxMember m  
  inner join #tmpDupMem t  
    on m.ContractId = t.ContractId  
    and m.MemberId = t.MemberId  
where m.mapJobID = @intJobID  
group by  m.ContractId, m.MemberId  
  
  
update m  
set mapErrorCode = t.mapRecordID  
from DataIOiMaxMember m  
  inner join #tmpDupRecID t  
    on m.mapRecordID = t.mapRecordID  
where m.mapJobID = @intJobID  
  
select COUNT(*) as DupCount,ContractId,MemberId into #tmpDupMem2  
from DataIOiMaxMember  
where mapJobID = @intJobID  
and mapErrorCode IS NULL  
group by ContractId,MemberId  
having COUNT(*) > 1  
  
select max(mapRecordID) as mapRecordID,m.ContractId, m.MemberId into #tmpDupRecID2  
from DataIOiMaxMember m  
  inner join #tmpDupMem2 t  
    on m.ContractId = t.ContractId  
    and m.MemberId = t.MemberId  
where m.mapJobID = @intJobID  
and m.mapErrorCode IS NULL  
group by  m.ContractId, m.MemberId  
  
update m  
set mapErrorCode = t.mapRecordID  
from DataIOiMaxMember m  
  inner join #tmpDupRecID2 t  
    on m.mapRecordID = t.mapRecordID  
where m.mapJobID = @intJobID  

select COUNT(*) as DupCount,ContractId,MemberId into #tmpDupMem3
from DataIOiMaxMember  
where mapJobID = @intJobID  
and mapErrorCode IS NULL  
group by ContractId,MemberId  
having COUNT(*) > 1  
  
select max(mapRecordID) as mapRecordID,m.ContractId, m.MemberId into #tmpDupRecID3
from DataIOiMaxMember m  
  inner join #tmpDupMem3 t  
    on m.ContractId = t.ContractId  
    and m.MemberId = t.MemberId  
where m.mapJobID = @intJobID  
and m.mapErrorCode IS NULL  
group by  m.ContractId, m.MemberId  
  
update m  
set mapErrorCode = t.mapRecordID  
from DataIOiMaxMember m  
  inner join #tmpDupRecID3 t  
    on m.mapRecordID = t.mapRecordID  
where m.mapJobID = @intJobID  

drop table #tmpDupRecID  
drop table #tmpDupRecID2  
drop table #tmpDupRecID3
drop table #tmpDupMem  
drop table #tmpDupMem2  
drop table #tmpDupMem3  
  
  
  
  
    
SET @x =     
(--iMax    
 SELECT    
  (--FileMetaData     
   SELECT     
    FileVersion,    
    SponsorCount,    
    ContractCount,    
    SenderID,    
    SentDate,    
    SentTime,    
    ReceiverID,      
    SponsorCarrierID,    
    UsageInd        
   FROM DataIOiMaxFileMetaData    
   WHERE mapJobID = @intJobID    
   FOR XML PATH('FileMetaData'), TYPE    
  ),    
  (--Sender    
   SELECT    
    InsurerName,    
    (--Sponsors    
     SELECT           
      (--Sponsor    
       SELECT     
        Sponsor.Name,    
        Sponsor.GroupIdentifier,    
        (--Contracts    
         SELECT     
          (--Contract    
           SELECT                 
            SubscriberID,    
            (--Member    
             SELECT     
              PrimaryStreet as [Address/PrimaryStreet],    
              SecondaryStreet as [Address/SecondaryStreet],    
              City   as [Address/City],    
              County   as [Address/County],    
              State   as [Address/State],    
              PostalCode  as [Address/PostalCode],    
              CountryCode  as [Address/CountryCode],    
              FirstName,    
              MiddleName,    
              LastName,    
              Suffix,                  
              Relationship,                  
              SSN,    
              Gender,                  
              BirthDate,    
              (--Benefits    
               SELECT    
                (--Benefit    
                 SELECT    
                  BenefitType as [@BenefitType],                      
                  TransactionType,    
                  CoverageIndicator,    
                  ProductID,    
                  CoverageLevel,    
                  CoverageAmount,    
                  CoverageEffectiveDate,    
                  CoverageEndDate,    
                  PreTaxIndicator,    
                  TotalCost as [Premium/TotalCost],    
                  SponsorCost as [Premium/SponsorCost],    
                  MemberCost as [Premium/MemberCost]    
                 FROM DataIOiMaxBenefit Benefit    
                 WHERE mapJobID = @intJobID    
                  AND MemberId = Member.MemberId    
                  AND mapErrorCode IS NULL    
                 FOR XML PATH('Benefit'), TYPE, Root  ('Benefits')      
                )    
--               FOR XML PATH('Benefits'), TYPE    
-- Changed to remove blank Benefits section. Added ",Root  ('Benefits')  " to "FOR XML PATH('Benefit'), TYPE" and commented out "FOR XML PATH('Benefits'), TYPE"    
              )    
             FROM DataIOiMaxMember Member    
             WHERE Member.mapJobID = @intJobID    
              AND Member.ContractId = Contract.ContractId    
              AND mapErrorCode IS NULL    
             FOR XML PATH('Member'), TYPE    
            )    
           FROM DataIOiMaxContract Contract    
           WHERE Contract.mapJobID = @intJobID    
            AND Contract.SponsorId = Sponsor.SponsorId    
            AND mapErrorCode IS NULL    
           FOR XML PATH('Contract'), TYPE    
          )    
         FOR XML PATH('Contracts'), TYPE    
        )    
       FROM DataIOiMaxSponsor Sponsor    
       WHERE Sponsor.mapJobID = @intJobID    
        AND Sponsor.SenderId = Sender.SenderId    
        AND mapErrorCode IS NULL    
       FOR XML PATH('Sponsor'), TYPE    
      )    
     FOR XML PATH('Sponsors'), TYPE    
    )    
   FROM DataIOiMaxSender Sender    
   WHERE Sender.mapJobID = @intJobID    
    AND mapErrorCode IS NULL    
   FOR XML PATH('Sender'), TYPE    
  )    
 FOR XML PATH('iMax')    
)    
    
--SET @x.modify('insert ( attribute xsi:schemaLocation {""}) into (/iMax)[1]')    
--SET @x.modify( 'delete iMax/@xsi:schemaLocation' )    
SELECT @x    
    
END TRY    
BEGIN CATCH    
    
 --Get the SP Name    
 SELECT @varSPName = OBJECT_NAME(@@PROCID)    
     
 -- Store the Error Message in the var    
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
     
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 RAISERROR(@varMessage, 16, 1)    
    
END CATCH;    

go
dba.stagetodbo
go
