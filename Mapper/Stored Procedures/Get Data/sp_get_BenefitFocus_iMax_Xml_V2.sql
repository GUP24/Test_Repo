CREATE PROCEDURE [STAGE].[sp_get_BenefitFocus_iMax_Xml_V2]  
(  
 @intJobID int  
)   
AS  
  
/*************************************************************************
Purpose :	Returns XML data in the iMax format
Inputs	:	
Returns	:	
Created	:	01/27/2016
History	:	

**************************************************************************
EXEC sp_get_BenefitFocus_iMax_Xml_V2	4425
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
                 FROM DataIOiMaxBenefitV2 Benefit  
                 WHERE mapJobID = @intJobID  
                  AND MemberId = Member.MemberId  
                  AND mapErrorCode IS NULL  
                 FOR XML PATH('Benefit'), TYPE, Root  ('Benefits')    

                )  
              )  
             FROM DataIOiMaxMemberV2 Member  
             WHERE Member.mapJobID = @intJobID  
              AND Member.ContractId = Contract.ContractId  
              AND mapErrorCode IS NULL  
              ORDER BY MemberSortOrder
             FOR XML PATH('Member'), TYPE  

            )  
           FROM DataIOiMaxContractV2 Contract  
           WHERE Contract.mapJobID = @intJobID  
            AND Contract.SponsorId = Sponsor.SponsorId  
            AND mapErrorCode IS NULL  
           FOR XML PATH('Contract'), TYPE  
          )  
         FOR XML PATH('Contracts'), TYPE  
        )  
       FROM DataIOiMaxSponsorV2 Sponsor  
       WHERE Sponsor.mapJobID = @intJobID  
        AND Sponsor.SenderId = Sender.SenderId  
        AND mapErrorCode IS NULL  
       FOR XML PATH('Sponsor'), TYPE  
      )  
     FOR XML PATH('Sponsors'), TYPE  
    )  
   FROM DataIOiMaxSenderV2 Sender  
   WHERE Sender.mapJobID = @intJobID  
    AND mapErrorCode IS NULL  
   FOR XML PATH('Sender'), TYPE  
  )  
 FOR XML PATH('iMax')  
)  
 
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
