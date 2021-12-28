CREATE PROCEDURE stage.sp_get_ASO_Report_Config_Settings
(
	@intJobID int
)  
  
AS  
  
/******************************************************************  
Purpose :	This proc will return the configuration settings for ASO 
			reports

Inputs  :   			  
    
Returns :   
  
Authors :	Jeremy Gannaway		03/16/2012
  
History:    
 
Notes:  

DECLARE @intJobID	datetime

EXEC sp_get_ASO_Report_Config_Settings @intJobID
  
*******************************************************************/  

SELECT 
	BenefitType.Value as BenefitType,
	ClientName.Value as ClientName,
	EmailJobName.Value as EmailJobName,
	PayGroup.Value as PayGroup,
	PEGs.Value as PEGs,
	PeriodEndOffset.Value as PeriodEndOffset, 
	PeriodFrequency.Value as PeriodFrequency,
	PeriodLength.Value as PeriodLength,
	Policy.Value as Policy,
	Password.Value as Password

FROM
		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'BenefitType') BenefitType
			
	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'ClientName') ClientName	ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'EmailJobName') EmailJobName	ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PayGroup') PayGroup	ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PEGs') PEGs	ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PeriodEndOffset') PeriodEndOffset ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PeriodFrequency') PeriodFrequency ON 1 = 1

	FULL OUTER JOIN 

		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PeriodLength') PeriodLength	ON 1 = 1

	FULL OUTER JOIN 
		
		(SELECT Value
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'Policy') Policy ON 1 = 1
	
	FULL OUTER JOIN
		
		(SELECT Password as Value
		FROM mapJobZip
		WHERE mapJobsID = @intJobID
			AND Active = 1) Password ON 1 = 1
			
RETURN  
  
GO

EXEC	dba.StageToDBO

GO