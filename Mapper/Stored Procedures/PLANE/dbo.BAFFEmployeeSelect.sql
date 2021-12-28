/****** Object:  Stored Procedure dbo.BAFFEmployeeSelect    Script Date: 11/20/2006 3:24:23 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[BAFFEmployeeSelect]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFEmployeeSelect]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

  /****** Object:  Stored Procedure dbo.BAFFEmployeeSelect    Script Date: 11/20/2006 3:24:23 PM ******/  
CREATE PROCEDURE BAFFEmployeeSelect  
 @EmployerID Int  
AS  
  
Set nocount on  
  
select   
  P.EmployerID,  
  P.PersonID,  
  P.SSN,  
  P.LName,  
  P.MName,  
  P.FName,  
  Cast (P.DateOfBirth as datetime(8)) AS DateOfBirth,  
  P.Gender,  
  MS.MaritalStatusDesc,  
  Case P.BirthState when null then 'XX' when '' then 'XX' else P.BirthState end as BirthState,
  Cast(P.DateOfHire as datetime(8)) AS DateOfHire,  
  P.HoursPerWeek,  
  P.Salary,  
  P.LocationInfo,  
  P.ClassID,  
  PF.NbrPayPeriods,  
  P.Address1,  
  P.Address2,  
  P.City,  
  P.State,  
  P.Zip,  
  P.PhoneWork,  
  P.PhoneHome,  
  P.DataChangeDate,  
  P.Bonus,  
  P.EmployeeNumber,  
  P.ElectionStatusID,  
  ISNULL(SIS.InterviewStatusID, P.InterviewStatusID) as InterviewStatusID,
  P.Shift,  
  P.Duties,  
  P.EmploymentTypeID,  
  P.BillUnit,  
  P.PayType,  
  case SBS.SignatureDateTime   
   when null then '0'   
   else Cast(SBS.SignatureDateTime as datetime(8))   
  end as BEASignatureDate,  
  el.LocationDesc  
from  Person P  
  join EmployerClass C    					on  P.EmployerID     	=  C.EmployerID  
              								and P.ClassID        	=  C.ClassID  
  join UPCPayFrequency PF    				on  C.PayFrequencyID  	=  PF.PayFrequencyID  
  join UPCMaritalStatus MS   				on  P.MaritalStatusID   =  MS.MaritalStatusID  
  join employerlocation el    				on  el.employerid   	=  p.employerid  
           									and el.locationid   	=  p.locationid   
  left join SelectionBEASignature SBS 		on  P.EmployerID   		=  SBS.EmployerID  
          				 					and P.PersonID    		=  SBS.PersonID  
           									and SBS.DocumentTypeID  =  32  
  left join SelectionInterviewStatus SIS 	on  P.EmployerID   		=  SIS.EmployerID  
          				 					and P.PersonID    		=  SIS.PersonID  
 
where  P. EmployerID = @EmployerID  
  
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

