



--drop FUNCTION [dbo].[mapGetBusinessDate] 
--drop FUNCTION [stage].[mapGetBusinessDate] 
--EXEC	dba.UDFStageToDBO 

CREATE FUNCTION [stage].[mapGetBusinessDate] (@option smallint,@format int)  

/******************************************************************
Purpose :   This Proc will return a Business Date based on the option provided. 
			

Inputs  :   @Option
			There are 11 options: 
			1=Todays Date
			2=Yesterdays Date
			3=Last Day of Last Week
			4=Last Day of Current Week
			5=Last Day of Previous Month
			6=Last Day of Current Month
			7=First Day of Previous Month
			8=Last Day of Previous Quarter
			9=First Day of Previous Quarter
			10=Previous Thursday
			11=Previous Sunday
			12=Previous Saturday
		
			@Format
			Valid Date Format e.g. 101
		
Returns :   @BusinessDate		

Authors	:	G Finn				10/12/2010

History:	
		G Finn	01/19/2011 - Added new option 7 and fixed option 5 
		G Finn	02/17/2011 - Added new option 8,9,10
		Patrick Killalea 05/12/2011	- Added new option 11
		G Finn	12/21/2012 - Added new option 12
Notes:		
*******************************************************************/

RETURNS VARCHAR(10)

BEGIN 
	/*
	DECLARE @option 		smallint
	DECLARE @format			int

	SET 	@option= 3
	SET 	@format= 3
	*/
	
 

	DECLARE @BusinessDate   datetime
	
	

	SELECT @BusinessDate   = CASE @option
							 WHEN '1' THEN  
								getdate()
							 WHEN '2' THEN 
								DATEADD(day,-1,getdate())
							 WHEN '3' THEN 
								DATEADD(wk,DATEDIFF(wk,7,GETDATE()),6)
							 WHEN '4' THEN 
								DATEADD(wk,DATEDIFF(wk,0,GETDATE()),6)
							 WHEN '5' THEN 
								DATEADD(dd,-(DAY(GETDATE())),GETDATE())
							 WHEN '6' THEN 
								DATEADD(dd,-(DAY(DATEADD(mm,1,getdate()))),DATEADD(mm,1,getdate()))
							 WHEN '7' THEN 
								DATEADD(dd,-(DAY(DATEADD(mm,-1,getdate())))+1,DATEADD(mm,-1,getdate()))
							 WHEN '8' THEN
								DATEADD(dd,-1,DATEADD(qq, DATEDIFF(qq,0,getdate() ), 0))
							 WHEN '9' THEN
								DATEADD(qq,DATEDIFF(qq,0,GETDATE())-1,0)
							WHEN '10' THEN		
								CASE         
								   WHEN DATEPART(dw,getdate()) >=6 THEN        
										DATEADD(day,5-DATEPART(dw,getdate()),getdate())        
								   ELSE        
										  DATEADD(day,5-DATEPART(dw,getdate())-7,getdate())        
								 END
							WHEN '11' THEN		
								CASE         
								   WHEN DATEPART(dw,getdate()) >=6 THEN        
										DATEADD(day,1-DATEPART(dw,getdate()),getdate())        
								   ELSE        
										  DATEADD(day,1-DATEPART(dw,getdate()),getdate())        
								 END
							WHEN '12' THEN	
								DATEADD(DAY,-7,DATEADD(wk, DATEDIFF(wk, -2 ,getdate()), -2)) 	 
							END
						



	RETURN CONVERT(VARCHAR(10),@BusinessDate,@format) 
END









go
dba.stagetodbo
go
